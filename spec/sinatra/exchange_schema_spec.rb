require 'spec_helper'

describe Sinatra::ExchangeSchema do
  let(:test_app) do
    Class.new(Sinatra::Base) do
      register Sinatra::ExchangeSchema

      endpoint :post, '/test' do
        summary 'Test endpoint'
        body do
          string :name, required: true
          integer :count
        end
      end

      endpoint :get, '/test' do
        summary 'Test GET'
        query do
          string :status, enum: %w[active inactive]
        end
      end

      endpoint :post, '/test_with_response' do
        summary 'With response schema'
        body do
          string :name, required: true
        end
        response 200 do
          string :id, required: true
          string :name
        end
        response 400 do
          string :error, required: true
        end
      end

      endpoint :post, '/test_invalid_response' do
        summary 'Returns invalid response'
        body do
          string :name, required: true
        end
        response 200 do
          string :id, required: true
        end
      end

      endpoint :post, '/test_500_response' do
        summary 'Returns 500'
        body do
          string :name, required: true
        end
        response 200 do
          string :id, required: true
        end
      end

      endpoint :post, '/test_plain_response' do
        summary 'Returns plain text'
        body do
          string :name, required: true
        end
        response 200 do
          string :id, required: true
        end
      end

      post '/test' do
        [200, {}, 'ok']
      end

      get '/test' do
        [200, {}, 'ok']
      end

      post '/test_with_response' do
        content_type :json
        if request.path_info.include?('fail')
          status 400
          { error: 'bad request' }.to_json
        else
          { id: '123', name: 'hello' }.to_json
        end
      end

      post '/test_with_response/fail' do
        content_type :json
        status 400
        { error: 'bad request' }.to_json
      end

      post '/test_invalid_response' do
        content_type :json
        { name: 'no_id' }.to_json
      end

      post '/test_500_response' do
        content_type :json
        status 500
        { unexpected: true }.to_json
      end

      post '/test_plain_response' do
        'plain text response'
      end

      endpoint :delete, '/test_map_response' do
        summary 'Returns a map'
        response 200, values: { 'type' => %w[boolean string] }
      end

      delete '/test_map_response' do
        content_type :json
        { '17' => true, '42' => 'not found' }.to_json
      end

      endpoint :delete, '/test_map_response/fail' do
        summary 'Returns a map with a wrong value'
        response 200, values: { 'type' => %w[boolean string] }
      end

      delete '/test_map_response/fail' do
        content_type :json
        { '17' => true, '42' => 1 }.to_json
      end

      endpoint :get, '/test_csv_response' do
        summary 'Returns CSV'
        response 200, content: 'text/csv'
      end

      get '/test_csv_response' do
        content_type 'text/csv'
        # a body that parses as JSON, so only the declared media type keeps it out of validation
        "[1,2]\n"
      end

      endpoint :get, '/test_two_forms' do
        summary 'Returns CSV, or JSON when it cannot'
        response 200, content: 'text/csv'
        response 200, content: 'application/problem+json'
        response 200 do
          string :error, required: true
        end
      end

      get '/test_two_forms' do
        case params['form']
        when 'csv'
          content_type 'text/csv'
          "a,b\n"
        when 'json'
          content_type :json
          { error: 'no file' }.to_json
        when 'problem'
          content_type 'application/problem+json'
          { unexpected: true }.to_json
        when 'upper'
          content_type 'Application/JSON; charset=utf-8'
          { unexpected: true }.to_json
        else
          content_type :json
          { unexpected: true }.to_json
        end
      end

      endpoint :post, '/test_array_response' do
        summary 'Array response'
        body do
          string :name, required: true
        end
        response 200 do
          string :id, required: true
          string :name
        end
      end

      endpoint :post, '/test_invalid_array_response' do
        summary 'Invalid array response'
        body do
          string :name, required: true
        end
        response 200 do
          string :id, required: true
        end
      end

      endpoint :post, '/test_empty_array_response' do
        summary 'Empty array response'
        body do
          string :name, required: true
        end
        response 200 do
          string :id, required: true
        end
      end

      post '/test_array_response' do
        content_type :json
        [{ id: '1', name: 'a' }, { id: '2', name: 'b' }].to_json
      end

      post '/test_invalid_array_response' do
        content_type :json
        [{ id: '1' }, { name: 'missing_id' }].to_json
      end

      post '/test_empty_array_response' do
        content_type :json
        [].to_json
      end

      endpoint :get, '/test_primitive_array' do
        summary 'Primitive array response'
        response 200, items: :string
      end

      endpoint :get, '/test_primitive_array_invalid' do
        summary 'Invalid primitive array response'
        response 200, items: :string
      end

      get '/test_primitive_array' do
        content_type :json
        %w[a b c].to_json
      end

      get '/test_primitive_array_invalid' do
        content_type :json
        [1, 2, 3].to_json
      end

      endpoint :get, '/test_object_array' do
        summary 'Object array response'
        response 200, items: :object do
          string :id, required: true
          string :token
        end
      end

      endpoint :get, '/test_object_array_invalid' do
        summary 'Invalid object array response'
        response 200, items: :object do
          string :id, required: true
          string :token
        end
      end

      endpoint :get, '/test_object_array_not_array' do
        summary 'Object array endpoint returning an object'
        response 200, items: :object do
          string :id, required: true
        end
      end

      get '/test_object_array' do
        content_type :json
        [{ id: '1', token: 'a' }, { id: '2', token: 'b' }].to_json
      end

      get '/test_object_array_invalid' do
        content_type :json
        [{ id: 1, token: 'a' }].to_json
      end

      get '/test_object_array_not_array' do
        content_type :json
        { id: '1' }.to_json
      end

      endpoint :post, '/test_values_body' do
        summary 'A body with a named key and any number of counted ones'
        body do
          string :name, required: true
          values :integer
        end
      end

      post '/test_values_body' do
        [200, {}, 'ok']
      end

      get '/no_schema' do
        'ok'
      end

      options '/no_schema' do
        'ok'
      end
    end
  end

  let(:app) { test_app.new }

  describe 'endpoint declarations' do
    it 'registers declarations' do
      declarations = test_app.endpoint_declarations
      expect(declarations.map(&:summary)).to include('Test endpoint', 'Test GET', 'With response schema')
    end

    it 'stores summary' do
      decl = test_app.endpoint_declarations.first
      expect(decl.summary).to eq('Test endpoint')
    end

    it 'builds body schema' do
      decl = test_app.endpoint_declarations.first
      expect(decl.body_schema['properties']).to have_key('name')
      expect(decl.body_schema['required']).to eq(['name'])
    end

    it 'builds query schema' do
      decl = test_app.endpoint_declarations.find { |d| d.summary == 'Test GET' }
      expect(decl.query_schema['properties']['status']['enum']).to eq(%w[active inactive])
    end

    it 'builds response schemas' do
      decl = test_app.endpoint_declarations.find { |d| d.summary == 'With response schema' }
      expect(decl.response_schemas.keys).to contain_exactly(200, 400)
      expect(decl.response_schemas[200]['properties']).to have_key('id')
      expect(decl.response_schemas[400]['required']).to eq(['error'])
    end
  end

  describe 'before filter validation' do
    include Rack::Test::Methods

    def app
      test_app
    end

    context 'with valid body' do
      it 'returns 200' do
        post '/test', { name: 'test', count: 1 }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with invalid body' do
      it 'raises SchemaValidationError' do
        expect do
          post '/test', { count: 'not_a_number' }.to_json, 'CONTENT_TYPE' => 'application/json'
        end.to raise_error(Sinatra::ExchangeSchema::RequestValidator::SchemaValidationError,
                           /schema validation failed/i)
      end
    end

    context 'with invalid body and :warn mode' do
      around do |example|
        Sinatra::ExchangeSchema.request_validation = :warn
        example.run
      ensure
        Sinatra::ExchangeSchema.request_validation = :strict
      end

      it 'does not raise' do
        post '/test', { count: 'not_a_number' }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with valid query params' do
      it 'returns 200' do
        get '/test', status: 'active'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with invalid query params' do
      it 'raises SchemaValidationError' do
        expect do
          get '/test', status: 'unknown'
        end.to raise_error(Sinatra::ExchangeSchema::RequestValidator::SchemaValidationError,
                           /schema validation failed/i)
      end
    end

    context 'with a body that declares values' do
      it 'accepts the keys it did not name when they fit' do
        post '/test_values_body', { name: 'hello', '17' => 3, '42' => 9 }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end

      it 'refuses one that does not fit' do
        expect do
          post '/test_values_body', { name: 'hello', '17' => 'three' }.to_json, 'CONTENT_TYPE' => 'application/json'
        end.to raise_error(Sinatra::ExchangeSchema::RequestValidator::SchemaValidationError, /17/)
      end
    end

    context 'with empty body' do
      it 'returns 200 without validation' do
        post '/test', '', 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with Protocol::Rack::Input as the request body (Falcon server)' do
      # Protocol::Rack::Input wraps async streaming I/O and has no pos method.
      # Simulate it with a middleware that replaces rack.input before the app sees it.
      let(:streaming_body) do
        Class.new do
          def initialize(str) = (@str = str)
          def read(*)        = @str
          def rewind         = nil
        end
      end

      let(:app) do
        klass = streaming_body
        inner = test_app
        Rack::Builder.new do
          use(Class.new do
            define_method(:initialize) { |app| @app = app }
            define_method(:call) do |env|
              env['rack.input'] = klass.new(env['rack.input'].read)
              @app.call(env)
            end
          end)
          run inner
        end.to_app
      end

      it 'skips validation and does not raise NoMethodError' do
        post '/test', { name: 'test' }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq 200
      end

      it 'skips validation even for an invalid body' do
        post '/test', { count: 'not_a_number' }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq 200
      end
    end
  end

  describe 'closed responses' do
    include Rack::Test::Methods

    let(:closed_app) do
      Class.new(Sinatra::Base) do
        register Sinatra::ExchangeSchema
        set :response_additional_properties, false

        endpoint :get, '/closed' do
          response 200 do
            string :id
            object :meta do
              string :source
            end
          end
        end
        get('/closed') { { id: '1', meta: { source: 'api', extra: true } }.to_json }

        endpoint :get, '/open' do
          response_additional_properties true
          response 200 do
            string :id
          end
        end
        get('/open') { { id: '1', extra: true }.to_json }
      end
    end

    def app
      closed_app
    end

    it 'refuses a key a nested object never declared' do
      expect { get '/closed' }.to raise_error(
        Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError, %r{/meta/extra}
      )
    end

    it 'leaves an endpoint that opts out open' do
      get '/open'
      expect(last_response.status).to eq(200)
    end

    it 'is open unless set, so a declaration elsewhere stays as written' do
      expect(Sinatra::ExchangeSchema.response_additional_properties).to be true
      declaration = test_app.endpoint_declarations.find { |decl| decl.path == '/test_with_response' }
      expect(declaration.json_schema(200)).not_to have_key('additionalProperties')
    end
  end

  describe 'after filter response validation' do
    include Rack::Test::Methods

    def app
      test_app
    end

    context 'with valid 200 response' do
      it 'returns without error' do
        post '/test_with_response', { name: 'hello' }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with invalid response body' do
      it 'raises ResponseSchemaValidationError' do
        expect do
          post '/test_invalid_response', { name: 'hello' }.to_json, 'CONTENT_TYPE' => 'application/json'
        end.to raise_error(Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError,
                           /Response schema validation failed/i)
      end
    end

    context 'with invalid response and :warn mode' do
      around do |example|
        Sinatra::ExchangeSchema.response_validation = :warn
        example.run
      ensure
        Sinatra::ExchangeSchema.response_validation = :strict
      end

      it 'logs without raising' do
        post '/test_invalid_response', { name: 'hello' }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with no response schema declared' do
      it 'passes through without validation' do
        post '/test', { name: 'hello' }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with undeclared status code' do
      it 'skips validation' do
        post '/test_500_response', { name: 'hello' }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(500)
      end
    end

    context 'with non-JSON response' do
      it 'skips gracefully' do
        post '/test_plain_response', { name: 'hello' }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with a map response' do
      it 'passes values of the declared type under any key' do
        delete '/test_map_response'
        expect(last_response.status).to eq(200)
      end

      it 'raises on a value of another type' do
        expect { delete '/test_map_response/fail' }.
          to raise_error(Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError, %r{/42})
      end
    end

    context 'with a response declared under another media type' do
      it 'skips validation even when the body parses as JSON' do
        get '/test_csv_response'
        expect(last_response.status).to eq(200)
        expect(last_response.body).to eq("[1,2]\n")
      end
    end

    context 'with a status declared in several forms' do
      it 'leaves the non-JSON form alone' do
        get '/test_two_forms', form: 'csv'
        expect(last_response.body).to eq("a,b\n")
      end

      it 'validates the JSON form against its schema' do
        get '/test_two_forms', form: 'json'
        expect(last_response.status).to eq(200)
      end

      it 'raises on a JSON body that misses the form' do
        expect { get '/test_two_forms' }.
          to raise_error(Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError, /error/)
      end

      it 'reads the media type case-insensitively' do
        expect { get '/test_two_forms', form: 'upper' }.
          to raise_error(Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError, /error/)
      end

      it 'leaves another JSON-based media type to its own form' do
        get '/test_two_forms', form: 'problem'
        expect(last_response.status).to eq(200)
      end
    end
  end

  describe 'streamed response validation' do
    include Rack::Test::Methods

    let(:warnings) { [] }

    let(:streaming_app) do
      captured = warnings
      Class.new(Sinatra::Base) do
        register Sinatra::ExchangeSchema

        define_method(:on_exchange_schema_warning) do |type, message, context|
          captured << { type: type, message: message, context: context }
        end

        helpers do
          # hands the whole body over before writing it, the way a streaming route does
          def stream_checked(body, **options)
            stream do |out|
              validate_response_body(body, **options)
              out << body
            end
          end
        end

        endpoint :get, '/streamed' do
          response 200 do
            string :id, required: true
          end
        end
        get '/streamed' do
          content_type :json
          stream_checked(params['id'] ? { id: params['id'] }.to_json : { name: 'no id' }.to_json)
        end

        endpoint :get, '/streamed_warn' do
          response_validation :warn
          response 200 do
            string :id, required: true
          end
        end
        get '/streamed_warn' do
          content_type :json
          stream_checked({ name: 'no id' }.to_json)
        end

        endpoint :get, '/streamed_not_handed_over' do
          response 200 do
            string :id, required: true
          end
        end
        get '/streamed_not_handed_over' do
          content_type :json
          stream { |out| out << { name: 'no id' }.to_json }
        end

        endpoint :get, '/streamed_two_forms' do
          response 200, content: 'text/csv'
          response 200 do
            string :error, required: true
          end
        end
        get '/streamed_two_forms' do
          if params['form'] == 'csv'
            content_type 'text/csv'
            # a body that parses as JSON, so only the media type sent keeps it out of validation
            stream_checked("[1,2]\n")
          else
            content_type :json
            stream_checked({ unexpected: true }.to_json)
          end
        end

        endpoint :post, '/streamed_created' do
          response 201 do
            string :id, required: true
          end
        end
        post '/streamed_created' do
          content_type :json
          status 201
          stream_checked({ name: 'no id' }.to_json)
        end

        # both routes change the status inside the stream block, after the response has left as 200
        endpoint :get, '/streamed_status_moved' do
          response 200 do
            string :id, required: true
          end
        end
        get '/streamed_status_moved' do
          content_type :json
          stream do |out|
            status 404
            json = { name: 'no id' }.to_json
            validate_response_body(json)
            out << json
          end
        end

        endpoint :get, '/streamed_status_named' do
          response 200 do
            string :id, required: true
          end
        end
        get '/streamed_status_named' do
          content_type :json
          stream do |out|
            status 404
            json = { name: 'no id' }.to_json
            validate_response_body(json, status: 200)
            out << json
          end
        end
      end
    end

    def app
      streaming_app
    end

    it 'writes a body that matches its declaration' do
      get '/streamed', id: '1'
      expect(last_response.status).to eq(200)
      expect(last_response.body).to eq('{"id":"1"}')
      expect(warnings).to be_empty
    end

    it 'reports a violation under :warn once and writes the body' do
      get '/streamed_warn'
      expect(last_response.body).to eq('{"name":"no id"}')
      expect(warnings).to match([
        {
          type: :response_validation,
          message: 'Response schema validation failed: GET /streamed_warn 200',
          context: a_hash_including(status: 200, errors: a_collection_including(a_hash_including(type: 'required')))
        }
      ])
    end

    it 'raises under :strict after the status has left, and withholds the body' do
      status, _headers, body = streaming_app.call(Rack::MockRequest.env_for('/streamed'))
      written = []

      expect(status).to eq(200)
      expect { body.each { |chunk| written << chunk } }.
        to raise_error(Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError, %r{GET /streamed 200})
      expect(written).to be_empty
      expect(warnings.size).to eq(1)
    end

    it 'leaves a stream the route does not hand over unvalidated' do
      get '/streamed_not_handed_over'
      expect(last_response.body).to eq('{"name":"no id"}')
      expect(warnings).to be_empty
    end

    context 'with a status declared in several forms' do
      it 'leaves the non-JSON form alone' do
        get '/streamed_two_forms', form: 'csv'
        expect(last_response.body).to eq("[1,2]\n")
        expect(warnings).to be_empty
      end

      it 'raises on a JSON body that misses the form' do
        expect { get '/streamed_two_forms' }.
          to raise_error(Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError, /error/)
      end
    end

    context 'with the status the body is validated against' do
      it 'takes the one the response left with' do
        expect { post '/streamed_created' }.to raise_error(
          Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError, %r{POST /streamed_created 201}
        )
      end

      it 'follows the response when the route has changed it since' do
        get '/streamed_status_moved'
        expect(last_response.status).to eq(200)
        expect(warnings).to be_empty
      end

      it 'takes the one the route names' do
        expect { get '/streamed_status_named' }.to raise_error(
          Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError, %r{GET /streamed_status_named 200}
        )
      end
    end
  end

  describe 'array request body validation' do
    include Rack::Test::Methods

    def app
      test_app
    end

    context 'with valid array body' do
      it 'validates all elements' do
        post '/test', [{ name: 'a', count: 1 }, { name: 'b', count: 2 }].to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with invalid element in array body' do
      it 'raises SchemaValidationError for the invalid element' do
        expect do
          post '/test', [{ name: 'valid' }, { count: 'not_a_number' }].to_json, 'CONTENT_TYPE' => 'application/json'
        end.to raise_error(Sinatra::ExchangeSchema::RequestValidator::SchemaValidationError)
      end
    end

    context 'with empty array body' do
      it 'passes without error' do
        post '/test', [].to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end
    end
  end

  describe 'array response body validation' do
    include Rack::Test::Methods

    def app
      test_app
    end

    context 'with valid array response' do
      it 'validates all elements' do
        post '/test_array_response', { name: 'hello' }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with invalid element in array response' do
      it 'raises ResponseSchemaValidationError' do
        expect do
          post '/test_invalid_array_response', { name: 'hello' }.to_json, 'CONTENT_TYPE' => 'application/json'
        end.to raise_error(Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError)
      end
    end

    context 'with empty array response' do
      it 'passes without error' do
        post '/test_empty_array_response', { name: 'hello' }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end
    end
  end

  describe 'primitive type response validation' do
    include Rack::Test::Methods

    def app
      test_app
    end

    context 'with valid primitive array response' do
      it 'validates successfully' do
        get '/test_primitive_array'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with invalid primitive array response' do
      it 'raises ResponseSchemaValidationError' do
        expect do
          get '/test_primitive_array_invalid'
        end.to raise_error(Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError)
      end
    end
  end

  describe 'object array response validation' do
    include Rack::Test::Methods

    def app
      test_app
    end

    context 'with valid array of objects' do
      it 'validates successfully' do
        get '/test_object_array'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with invalid element in array of objects' do
      it 'raises ResponseSchemaValidationError' do
        expect do
          get '/test_object_array_invalid'
        end.to raise_error(Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError)
      end
    end

    context 'when endpoint returns a single object instead of an array' do
      it 'raises ResponseSchemaValidationError' do
        expect do
          get '/test_object_array_not_array'
        end.to raise_error(Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError)
      end
    end
  end

  describe 'endpoint_security propagation' do
    it 'applies controller-level endpoint_security to declarations' do
      app_class = Class.new(Sinatra::Base) do
        register Sinatra::ExchangeSchema
        set :endpoint_security, :bearer

        endpoint :get, '/secured' do
          summary 'Secured'
        end

        get('/secured') { 'ok' }
      end

      decl = app_class.endpoint_declarations.find { |d| d.summary == 'Secured' }
      expect(decl.security).to eq([{ 'bearer' => [] }])
    end

    it 'does not override explicit security :none' do
      app_class = Class.new(Sinatra::Base) do
        register Sinatra::ExchangeSchema
        set :endpoint_security, :bearer

        endpoint :get, '/public' do
          summary 'Public'
          security :none
        end

        get('/public') { 'ok' }
      end

      decl = app_class.endpoint_declarations.find { |d| d.summary == 'Public' }
      expect(decl.security).to eq([])
    end

    it 'leaves security nil when no controller default set' do
      decl = test_app.endpoint_declarations.find { |d| d.summary == 'Test endpoint' }
      expect(decl.security).to be_nil
    end
  end

  describe 'openapi_file propagation' do
    it 'applies controller-level openapi_file to declarations' do
      app_class = Class.new(Sinatra::Base) do
        register Sinatra::ExchangeSchema
        set :openapi_file, 'admin.yaml'

        endpoint :get, '/admin' do
          summary 'Admin endpoint'
        end

        get('/admin') { 'ok' }
      end

      decl = app_class.endpoint_declarations.find { |d| d.summary == 'Admin endpoint' }
      expect(decl.openapi_file).to eq('admin.yaml')
    end

    it 'endpoint-level openapi_file overrides controller-level' do
      app_class = Class.new(Sinatra::Base) do
        register Sinatra::ExchangeSchema
        set :openapi_file, 'admin.yaml'

        endpoint :get, '/special' do
          summary 'Special endpoint'
          openapi_file 'special.yaml'
        end

        get('/special') { 'ok' }
      end

      decl = app_class.endpoint_declarations.find { |d| d.summary == 'Special endpoint' }
      expect(decl.openapi_file).to eq('special.yaml')
    end

    it 'leaves openapi_file nil when no controller default set' do
      decl = test_app.endpoint_declarations.find { |d| d.summary == 'Test endpoint' }
      expect(decl.openapi_file).to be_nil
    end
  end

  describe 'missing endpoint schema detection' do
    include Rack::Test::Methods

    def app
      test_app
    end

    context 'with :warn mode' do
      around do |example|
        Sinatra::ExchangeSchema.missing_schema = :warn
        example.run
      ensure
        Sinatra::ExchangeSchema.missing_schema = :strict
      end

      it 'does not raise' do
        get '/no_schema'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with :strict mode' do
      it 'raises MissingEndpointSchemaError' do
        expect { get '/no_schema' }.to raise_error(
          Sinatra::ExchangeSchema::MissingEndpointSchemaError,
          /No endpoint schema declared for GET \/no_schema/
        )
      end
    end

    context 'with :off mode' do
      around do |example|
        Sinatra::ExchangeSchema.missing_schema = :off
        example.run
      ensure
        Sinatra::ExchangeSchema.missing_schema = :strict
      end

      it 'does not warn or raise' do
        get '/no_schema'
        expect(last_response.status).to eq(200)
      end
    end

    context 'with OPTIONS request' do
      it 'does not warn or raise' do
        options '/no_schema'
        expect(last_response.status).to eq(200)
      end
    end
  end

  describe 'per-endpoint validation modes' do
    include Rack::Test::Methods

    context 'endpoint overrides controller and app-wide for request_validation' do
      let(:app_class) do
        Class.new(Sinatra::Base) do
          register Sinatra::ExchangeSchema

          endpoint :post, '/strict_endpoint' do
            summary 'Strict endpoint'
            request_validation :strict
            body do
              string :name, required: true
            end
          end

          endpoint :post, '/off_endpoint' do
            summary 'Off endpoint'
            request_validation :off
            body do
              string :name, required: true
            end
          end

          post('/strict_endpoint') { 'ok' }
          post('/off_endpoint') { 'ok' }
        end
      end

      def app
        app_class
      end

      around do |example|
        Sinatra::ExchangeSchema.request_validation = :warn
        example.run
      ensure
        Sinatra::ExchangeSchema.request_validation = :strict
      end

      it 'raises for :strict endpoint even when app-wide is :warn' do
        expect do
          post '/strict_endpoint', { count: 1 }.to_json, 'CONTENT_TYPE' => 'application/json'
        end.to raise_error(Sinatra::ExchangeSchema::RequestValidator::SchemaValidationError)
      end

      it 'skips validation for :off endpoint' do
        post '/off_endpoint', { count: 1 }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end
    end

    context 'endpoint overrides controller for response_validation' do
      let(:app_class) do
        Class.new(Sinatra::Base) do
          register Sinatra::ExchangeSchema
          set :response_validation, :warn

          endpoint :post, '/strict_response' do
            summary 'Strict response'
            response_validation :strict
            body do
              string :name, required: true
            end
            response 200 do
              string :id, required: true
            end
          end

          post '/strict_response' do
            content_type :json
            { name: 'no_id' }.to_json
          end
        end
      end

      def app
        app_class
      end

      around do |example|
        Sinatra::ExchangeSchema.response_validation = :warn
        example.run
      ensure
        Sinatra::ExchangeSchema.response_validation = :strict
      end

      it 'raises for :strict endpoint even when controller is :warn' do
        expect do
          post '/strict_response', { name: 'hello' }.to_json, 'CONTENT_TYPE' => 'application/json'
        end.to raise_error(Sinatra::ExchangeSchema::ResponseValidator::ResponseSchemaValidationError)
      end
    end
  end

  describe 'per-controller validation modes' do
    include Rack::Test::Methods

    context 'controller overrides app-wide' do
      let(:app_class) do
        Class.new(Sinatra::Base) do
          register Sinatra::ExchangeSchema
          set :request_validation, :off

          endpoint :post, '/controller_off' do
            summary 'Controller off'
            body do
              string :name, required: true
            end
          end

          post('/controller_off') { 'ok' }
        end
      end

      def app
        app_class
      end

      it 'uses controller setting over app-wide :strict' do
        post '/controller_off', { count: 1 }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end
    end

    context 'controller sets :strict for missing_schema' do
      let(:app_class) do
        Class.new(Sinatra::Base) do
          register Sinatra::ExchangeSchema
          set :missing_schema, :strict

          get('/unregistered') { 'ok' }
        end
      end

      def app
        app_class
      end

      around do |example|
        Sinatra::ExchangeSchema.missing_schema = :off
        example.run
      ensure
        Sinatra::ExchangeSchema.missing_schema = :strict
      end

      it 'raises even when app-wide is :off' do
        expect { get '/unregistered' }.to raise_error(
          Sinatra::ExchangeSchema::MissingEndpointSchemaError
        )
      end
    end
  end

  describe 'on_exchange_schema_warning callback' do
    include Rack::Test::Methods

    context 'when defined on the controller' do
      let(:warnings) { [] }

      let(:app_class) do
        captured = warnings
        Class.new(Sinatra::Base) do
          register Sinatra::ExchangeSchema
          set :request_validation, :warn

          define_method(:on_exchange_schema_warning) do |type, message, context|
            captured << { type: type, message: message, context: context }
          end

          endpoint :post, '/callback_test' do
            summary 'Callback test'
            body do
              string :name, required: true
            end
          end

          post('/callback_test') { 'ok' }
        end
      end

      def app
        app_class
      end

      it 'receives type, message, and context' do
        post '/callback_test', { count: 1 }.to_json, 'CONTENT_TYPE' => 'application/json'

        expect(warnings.size).to eq(1)
        expect(warnings.first).to match(
          type: :request_validation,
          message: /schema validation failed/i,
          context: {
            method: 'POST',
            path: '/callback_test',
            errors: a_collection_including(a_hash_including(:field, :error, :type))
          }
        )
      end
    end

    context 'when not defined on the controller' do
      let(:app_class) do
        Class.new(Sinatra::Base) do
          register Sinatra::ExchangeSchema
          set :request_validation, :warn

          endpoint :post, '/no_callback' do
            summary 'No callback'
            body do
              string :name, required: true
            end
          end

          post('/no_callback') { 'ok' }
        end
      end

      def app
        app_class
      end

      it 'falls back to logger.warn' do
        fake_logger = instance_double(Logger, warn: nil)
        allow_any_instance_of(app_class).to receive(:logger).and_return(fake_logger)

        post '/no_callback', { count: 1 }.to_json, 'CONTENT_TYPE' => 'application/json'

        expect(fake_logger).to have_received(:warn).with(/schema validation failed/i)
      end
    end

    context 'with :strict mode and callback defined' do
      let(:warnings) { [] }

      let(:app_class) do
        captured = warnings
        Class.new(Sinatra::Base) do
          register Sinatra::ExchangeSchema
          set :request_validation, :strict

          define_method(:on_exchange_schema_warning) do |type, message, context|
            captured << { type: type, message: message, context: context }
          end

          endpoint :post, '/strict_callback' do
            summary 'Strict callback'
            body do
              string :name, required: true
            end
          end

          post('/strict_callback') { 'ok' }
        end
      end

      def app
        app_class
      end

      it 'calls callback AND raises' do
        expect do
          post '/strict_callback', { count: 1 }.to_json, 'CONTENT_TYPE' => 'application/json'
        end.to raise_error(Sinatra::ExchangeSchema::RequestValidator::SchemaValidationError)

        expect(warnings.size).to eq(1)
      end
    end

    context 'for missing_schema warnings' do
      let(:warnings) { [] }

      let(:app_class) do
        captured = warnings
        Class.new(Sinatra::Base) do
          register Sinatra::ExchangeSchema
          set :missing_schema, :warn

          define_method(:on_exchange_schema_warning) do |type, message, context|
            captured << { type: type, message: message, context: context }
          end

          get('/undeclared') { 'ok' }
        end
      end

      def app
        app_class
      end

      around do |example|
        Sinatra::ExchangeSchema.missing_schema = :off
        example.run
      ensure
        Sinatra::ExchangeSchema.missing_schema = :strict
      end

      it 'calls callback with :missing_schema type' do
        get '/undeclared'

        expect(warnings.size).to eq(1)
        expect(warnings.first).to match(
          type: :missing_schema,
          message: /No endpoint schema declared/,
          context: { method: 'GET', path: '/undeclared', errors: [] }
        )
      end
    end
  end

  describe 'mode validation' do
    it 'rejects invalid modes' do
      expect do
        Sinatra::ExchangeSchema.request_validation = :invalid
      end.to raise_error(ArgumentError, /Invalid mode/)
    end
  end

  describe '#current_endpoint_declaration helper' do
    include Rack::Test::Methods

    let(:captured) { [] }

    let(:app_class) do
      store = captured
      Class.new(Sinatra::Base) do
        register Sinatra::ExchangeSchema
        set :missing_schema, :off

        endpoint :get, '/scoped' do
          summary 'Scoped endpoint'
          security :bearer, scopes: ['articles:read']
        end

        get '/scoped' do
          store << current_endpoint_declaration
          'ok'
        end

        get '/unregistered' do
          store << current_endpoint_declaration
          'ok'
        end
      end
    end

    def app
      app_class
    end

    it 'returns the matched EndpointDeclaration' do
      get '/scoped'
      expect(captured.first).to be_a Sinatra::ExchangeSchema::EndpointDeclaration
      expect(captured.first.scopes).to eq ['articles:read']
    end

    it 'returns nil for unregistered routes' do
      get '/unregistered'
      expect(captured.first).to be_nil
    end
  end

  describe 'undeclared body keys' do
    include Rack::Test::Methods

    def app
      app_class
    end

    def post_undeclared(path)
      post path, { name: 'test', nmae: 'typo' }.to_json, 'CONTENT_TYPE' => 'application/json'
    end

    context 'by default' do
      let(:app_class) do
        Class.new(Sinatra::Base) do
          register Sinatra::ExchangeSchema

          endpoint :post, '/closed' do
            body { string :name, required: true }
          end

          endpoint :post, '/opted_out' do
            request_additional_properties true
            body { string :name, required: true }
          end

          endpoint :get, '/closed' do
            query { string :status }
          end

          post('/closed')    { 'ok' }
          post('/opted_out') { 'ok' }
          get('/closed')     { 'ok' }
        end
      end

      it 'rejects an undeclared body key' do
        expect { post_undeclared '/closed' }.
          to raise_error(Sinatra::ExchangeSchema::RequestValidator::SchemaValidationError,
                         /disallowed additional property/i)
      end

      it 'still accepts a declared body' do
        post '/closed', { name: 'test' }.to_json, 'CONTENT_TYPE' => 'application/json'
        expect(last_response.status).to eq(200)
      end

      it 'lets a single endpoint opt out' do
        post_undeclared '/opted_out'
        expect(last_response.status).to eq(200)
      end

      it 'leaves query parameters open' do
        get '/closed', status: 'active', cache_buster: '1'
        expect(last_response.status).to eq(200)
      end
    end

    context 'when a controller opts out' do
      let(:app_class) do
        Class.new(Sinatra::Base) do
          register Sinatra::ExchangeSchema
          set :request_additional_properties, true

          endpoint :post, '/inherits_controller' do
            body { string :name, required: true }
          end

          post('/inherits_controller') { 'ok' }
        end
      end

      it 'honours the controller over the app default' do
        post_undeclared '/inherits_controller'
        expect(last_response.status).to eq(200)
      end
    end

    context 'when the app opts out' do
      let(:app_class) do
        Class.new(Sinatra::Base) do
          register Sinatra::ExchangeSchema

          endpoint :post, '/inherits_app' do
            body { string :name, required: true }
          end

          post('/inherits_app') { 'ok' }
        end
      end

      around do |example|
        Sinatra::ExchangeSchema.request_additional_properties = true
        example.run
      ensure
        Sinatra::ExchangeSchema.request_additional_properties = false
      end

      it 'accepts an undeclared key' do
        post_undeclared '/inherits_app'
        expect(last_response.status).to eq(200)
      end
    end

    context 'under the alias additional_properties' do
      let(:app_class) do
        Class.new(Sinatra::Base) do
          register Sinatra::ExchangeSchema
          set :additional_properties, true

          endpoint :post, '/inherits_controller' do
            body { string :name, required: true }
          end

          endpoint :post, '/closed_again' do
            additional_properties false
            body { string :name, required: true }
          end

          post('/inherits_controller') { 'ok' }
          post('/closed_again')        { 'ok' }
        end
      end

      it 'reads a controller that sets it' do
        post_undeclared '/inherits_controller'
        expect(last_response.status).to eq(200)
      end

      it 'reads an endpoint that declares it' do
        expect { post_undeclared '/closed_again' }.
          to raise_error(Sinatra::ExchangeSchema::RequestValidator::SchemaValidationError)
      end

      it 'is the app-wide setting under both names' do
        Sinatra::ExchangeSchema.additional_properties = true
        expect(Sinatra::ExchangeSchema.request_additional_properties).to be true
        expect(Sinatra::ExchangeSchema.additional_properties).to be true
      ensure
        Sinatra::ExchangeSchema.request_additional_properties = false
      end

      it 'resolves under either name' do
        declaration = app_class.endpoint_declarations.first
        expect(Sinatra::ExchangeSchema.effective_mode(declaration, :additional_properties, app_class.settings)).to be true
        expect(Sinatra::ExchangeSchema.effective_mode(declaration, :request_additional_properties, app_class.settings)).to be true
      end
    end

    context 'when a controller sets the setting and its alias' do
      let(:app_class) do
        Class.new(Sinatra::Base) do
          register Sinatra::ExchangeSchema
          set :request_additional_properties, false
          set :additional_properties, true

          endpoint :post, '/closed' do
            body { string :name, required: true }
          end

          post('/closed') { 'ok' }
        end
      end

      it 'goes by the setting' do
        expect { post_undeclared '/closed' }.
          to raise_error(Sinatra::ExchangeSchema::RequestValidator::SchemaValidationError)
      end
    end
  end
end
