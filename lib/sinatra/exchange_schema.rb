# Sinatra extension that provides an +endpoint+ DSL for declaring
# request and response schemas on routes. Validates incoming requests
# and outgoing responses using a three-level mode system:
# app-wide, per-controller, and per-endpoint.
#
# Each validation concern (+request_validation+, +response_validation+,
# +missing_schema+) can be set to +:off+, +:warn+, or +:strict+. Two booleans close what the
# declarations leave open: +request_additional_properties+ a request body, also answering to
# +additional_properties+, and +response_additional_properties+ every object a response declares.
#
# == Usage
#
#   set :endpoint_security, :bearer
#
#   endpoint :post, '/articles' do
#     summary 'Create article'
#     request_validation :strict
#     body do
#       string :name, required: true
#     end
#   end
#
#   # For endpoints returning arrays of primitives, use items: instead of a block.
#   # The type describes each array item; the after-filter unwraps and validates.
#   endpoint :get, '/tags' do
#     summary 'List tags'
#     response 200, items: :string
#   end
#
require 'json'
require 'sinatra/base'
require_relative 'exchange_schema/version'
require_relative 'exchange_schema/builder'
require_relative 'exchange_schema/endpoint_declaration'
require_relative 'exchange_schema/request_validator'
require_relative 'exchange_schema/response_validator'
require_relative 'exchange_schema/openapi_generator'

module Sinatra
  module ExchangeSchema
    class MissingEndpointSchemaError < StandardError; end

    VALID_MODES = %i[off warn strict].freeze
    SETTING_ALIASES = { request_additional_properties: :additional_properties }.freeze

    class << self
      attr_reader :request_validation, :response_validation, :missing_schema
      attr_accessor :request_additional_properties, :response_additional_properties

      alias additional_properties request_additional_properties
      alias additional_properties= request_additional_properties=

      def request_validation=(mode)
        validate_mode!(mode)
        @request_validation = mode
      end

      def response_validation=(mode)
        validate_mode!(mode)
        @response_validation = mode
      end

      def missing_schema=(mode)
        validate_mode!(mode)
        @missing_schema = mode
      end

      private

      def validate_mode!(mode)
        return if VALID_MODES.include?(mode)

        raise ArgumentError, "Invalid mode #{mode.inspect}, must be one of #{VALID_MODES.inspect}"
      end
    end

    # App-wide defaults
    self.request_validation = :warn
    self.response_validation = :warn
    self.missing_schema = :warn
    self.request_additional_properties = false
    self.response_additional_properties = true

    # Called when a Sinatra app registers this extension.
    def self.registered(app)
      app.set :endpoint_declarations, [] unless app.respond_to?(:endpoint_declarations)
      app.set :endpoint_security, nil
      app.set :request_validation, nil
      app.set :response_validation, nil
      app.set :missing_schema, nil
      app.set :request_additional_properties, nil
      app.set :additional_properties, nil
      app.set :response_additional_properties, nil
      app.set :openapi_file, nil

      app.before do
        declaration = self.class.endpoint_declarations.find do |decl|
          decl.matches?(request.request_method, request.path_info)
        end
        next unless declaration

        env['endpoint_schema.declaration'] = declaration

        if declaration.body_schema && request.request_method != 'GET'
          unless request.body.respond_to?(:pos)
            logger.warn "Body schema validation skipped: rack.input (#{request.body.class}) is not seekable"
            next
          end
          begin
            request.body.rewind unless request.body.pos.zero?
            body_str = request.body.read
            request.body.rewind
            unless body_str.empty?
              payload = ::JSON.parse(body_str)
              payloads = payload.is_a?(Array) ? payload : [payload]
              payloads.each do |item|
                errors = ::Sinatra::ExchangeSchema::RequestValidator.call(item, declaration.body_schema)
                next unless errors

                context = { method: request.request_method, path: request.path_info, errors: errors }
                message = "Endpoint schema validation failed: #{context[:method]} #{context[:path]}"
                mode = ExchangeSchema.effective_mode(declaration, :request_validation, settings)
                ExchangeSchema.dispatch(mode, :request_validation, message, context, self)
              end
            end
          rescue ::JSON::ParserError
            # Body parsing is handled elsewhere; skip validation
          end
        end

        if declaration.query_schema
          query_hash = params.reject { |k, _| k.start_with?('splat', 'captures') }
          declaration.path_params.each { |p| query_hash.delete(p) }
          errors = ::Sinatra::ExchangeSchema::RequestValidator.call(query_hash, declaration.query_schema)
          if errors
            context = { method: request.request_method, path: request.path_info, errors: errors }
            message = "Endpoint schema validation failed: #{context[:method]} #{context[:path]}"
            mode = ExchangeSchema.effective_mode(declaration, :request_validation, settings)
            ExchangeSchema.dispatch(mode, :request_validation, message, context, self)
          end
        end
      end

      # A stream is not written yet when this runs, so its body does not parse here and is skipped
      app.after do
        validate_response_body(response.body)
      end

      # Warn about routes that have no endpoint schema declared
      app.after do
        next unless env['sinatra.route']
        next if env['endpoint_schema.declaration']
        next if %w[OPTIONS HEAD].include?(request.request_method)

        mode = ExchangeSchema.effective_mode(nil, :missing_schema, settings)
        next if mode == :off

        context = { method: request.request_method, path: request.path_info, errors: [] }
        message = "No endpoint schema declared for #{context[:method]} #{context[:path]}"
        ExchangeSchema.dispatch(mode, :missing_schema, message, context, self)
      end

      app.helpers do
        # Returns the EndpointDeclaration matched for the current request, or nil.
        # Use current_endpoint_declaration&.scopes to read declared OAuth scopes.
        def current_endpoint_declaration
          env['endpoint_schema.declaration']
        end

        # Validates a response body against the JSON form the matched endpoint declares for the
        # status, and dispatches each violation in the endpoint's mode.
        #
        # A route that streams calls it with the whole body before writing it to the stream. The
        # status and the headers have left by then, so a strict violation raises out of the stream
        # block: the body is never written and the response is cut off, under the status it went
        # out with. Pass +status:+ when the response's own status has changed since.
        def validate_response_body(body, status: response.status)
          declaration = current_endpoint_declaration
          schema = declaration&.json_schema(status)
          return unless schema
          # a status with several forms is validated only when the body sent is the JSON one; media
          # types compare case-insensitively, and another JSON-based type is its own form
          if declaration.response_forms(status).size > 1
            media_type = response.content_type.to_s.split(';').first.to_s.strip.downcase
            return unless media_type == EndpointDeclaration::JSON_CONTENT_TYPE
          end

          body_str = body.is_a?(Array) ? body.join : body.to_s
          return if body_str.empty?

          payload = ::JSON.parse(body_str)
          # Array-typed schemas validate the whole payload in one pass (JSONSchemer
          # checks the array type and each element). Object-typed schemas keep the
          # legacy unwrap — endpoints that declare an object but return an array
          # still pass validation element-wise.
          schema_type = Array(schema['type'])
          payloads = if schema_type.include?('array')
            [payload]
          else
            payload.is_a?(Array) ? payload : [payload]
          end
          payloads.each do |item|
            errors = ResponseValidator.call(item, schema)
            next unless errors

            context = { method: request.request_method, path: request.path_info, status: status, errors: errors }
            message = "Response schema validation failed: #{context[:method]} #{context[:path]} #{context[:status]}"
            mode = ExchangeSchema.effective_mode(declaration, :response_validation, settings)
            ExchangeSchema.dispatch(mode, :response_validation, message, context, self)
          end
        rescue ::JSON::ParserError
          # A body that is not JSON (plain text, a stream not yet written) is skipped
        end
      end
    end

    # Resolve the effective value of a setting, checking endpoint > controller > app-wide.
    # +nil+ at a level means "inherit", so a per-endpoint +false+ still wins over the app default.
    # +missing_schema+ has no endpoint level: it fires precisely when no declaration matched.
    # A setting that goes by an alias is read under both names: its own first, so a controller that
    # sets both is ruled by the one the gem documents.
    def self.effective_mode(declaration, concern, controller_settings)
      concern = SETTING_ALIASES.key(concern) || concern
      unless concern == :missing_schema
        endpoint_val = declaration&.send(concern)
        return endpoint_val unless endpoint_val.nil?
      end

      [concern, SETTING_ALIASES[concern]].compact.each do |name|
        controller_val = controller_settings.respond_to?(name) ? controller_settings.send(name) : nil
        return controller_val unless controller_val.nil?
      end

      send(concern)
    end

    # Dispatch a warning/error based on the effective mode.
    def self.dispatch(mode, type, message, context, controller_instance)
      return if mode == :off

      if controller_instance.respond_to?(:on_exchange_schema_warning)
        controller_instance.on_exchange_schema_warning(type, message, context)
      else
        controller_instance.logger.warn(message)
      end

      return unless mode == :strict

      case type
      when :request_validation
        raise RequestValidator::SchemaValidationError, "#{message} — #{context[:errors]}"
      when :response_validation
        raise ResponseValidator::ResponseSchemaValidationError, "#{message} — #{context[:errors]}"
      when :missing_schema
        raise MissingEndpointSchemaError, message
      end
    end

    # Declare an endpoint schema. Place directly above the corresponding
    # route handler. Accepts an optional block with +body+, +query+, +path+,
    # and/or +response+ sub-blocks that use the Builder DSL.
    def endpoint(http_method, path, &block)
      decl = ::Sinatra::ExchangeSchema::EndpointDeclaration.new(http_method, path)
      decl.instance_eval(&block) if block
      if !decl.security && settings.respond_to?(:endpoint_security) && settings.endpoint_security
        decl.security(settings.endpoint_security)
      end
      if !decl.openapi_file && settings.respond_to?(:openapi_file) && settings.openapi_file
        decl.openapi_file(settings.openapi_file)
      end
      decl.close_body! unless ExchangeSchema.effective_mode(decl, :request_additional_properties, settings)
      decl.close_responses! unless ExchangeSchema.effective_mode(decl, :response_additional_properties, settings)
      endpoint_declarations << decl
    end
  end

  register ExchangeSchema
end
