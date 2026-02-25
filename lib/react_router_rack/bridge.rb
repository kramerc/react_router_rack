# frozen_string_literal: true

require "nodo"

module ReactRouterRack
  class Bridge < Nodo::Core
    function :handle_request, <<~JS
      async (buildPath, method, url, headers, body) => {
        const { createRequestHandler } = require("react-router");
        const { createReadableStreamFromReadable } = require("@react-router/node");
        const { Readable } = require("node:stream");

        const build = require(buildPath);
        const handler = createRequestHandler(build);

        const requestHeaders = new Headers(headers);
        const init = { method, headers: requestHeaders };

        if (body && body.length > 0) {
          const nodeReadable = Readable.from([Buffer.from(body)]);
          init.body = createReadableStreamFromReadable(nodeReadable);
          init.duplex = "half";
        }

        const request = new Request(url, init);
        const response = await handler(request);
        const responseBody = await response.text();

        return {
          status: response.status,
          headers: Object.fromEntries(response.headers.entries()),
          body: responseBody
        };
      }
    JS
  end
end
