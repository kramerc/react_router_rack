# frozen_string_literal: true

module ReactRouterRack
  class Middleware
    def initialize(app, build_path:, public_path: nil)
      @app = app
      @build_path = build_path
      @public_path = public_path || File.expand_path("../../client", build_path)
      @bridge = Bridge.new
    end

    def call(env)
      static_response = serve_static(env)
      return static_response if static_response

      method = env["REQUEST_METHOD"]
      url = Rack::Request.new(env).url
      headers = extract_headers(env)
      body = env["rack.input"].read

      result = @bridge.handle_request(@build_path, method, url, headers, body)

      rack_headers = (result["headers"] || {}).transform_keys(&:downcase)
      [result["status"], rack_headers, [result["body"]]]
    end

    private

    def serve_static(env)
      path = Rack::Utils.unescape(env["PATH_INFO"].to_s)
      file_path = File.join(@public_path, path)

      return nil unless File.file?(file_path)

      ext = File.extname(file_path)
      content_type = Rack::Mime.mime_type(ext, "application/octet-stream")
      body = File.binread(file_path)

      headers = {
        "content-type" => content_type,
        "content-length" => body.bytesize.to_s
      }

      # Fingerprinted assets can be cached indefinitely
      headers["cache-control"] = "public, max-age=31536000, immutable" if path.start_with?("/assets/")

      [200, headers, [body]]
    end

    def extract_headers(env)
      env.each_with_object([]) do |(key, value), headers|
        next unless value

        if key.start_with?("HTTP_")
          name = key[5..].split("_").map(&:capitalize).join("-")
          headers << [name, value]
        elsif key == "CONTENT_TYPE"
          headers << ["Content-Type", value]
        elsif key == "CONTENT_LENGTH"
          headers << ["Content-Length", value]
        end
      end
    end
  end
end
