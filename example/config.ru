require "bundler/setup"
require "react_router_rack"

BUILD_PATH = File.expand_path("build/server/index.js", __dir__)

use ReactRouterRack::Middleware, build_path: BUILD_PATH

run do
  [200, {}, ["Hello from Rack!"]]
end
