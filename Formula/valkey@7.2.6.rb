class ValkeyAT726 < Formula
  desc "High-performance data structure server that primarily serves key/value workloads"
  homepage "https://valkey.io"
  url "https://github.com/valkey-io/valkey/archive/refs/tags/7.2.6.tar.gz"
  sha256 "5272f244deecd5655d805aabc71c84a7c7699bc4fa009dd7fc550806a042d512"
  license "BSD-3-Clause"
  head "https://github.com/valkey-io/valkey.git", branch: "unstable"

  livecheck do
    url :stable
    regex(/^v?(7\.2(?:\.\d+)+)$/i)
  end

  keg_only "it conflicts with valkey, redis and the Redis versions in this tap"

  depends_on "openssl@3"

  def install
    system "make", "install", "PREFIX=#{prefix}", "CC=#{ENV.cc}", "BUILD_TLS=yes"

    # Keep config, data, pid and log files separate from the Redis versions in this tap
    %w[run db/valkey@7.2.6 log].each { |p| (var/p).mkpath }

    # Fix up default conf file to match our paths
    inreplace "valkey.conf" do |s|
      s.gsub! "/var/run/valkey_6379.pid", var/"run/valkey@7.2.6.pid"
      s.gsub! "dir ./", "dir #{var}/db/valkey@7.2.6/"
      s.sub!(/^bind .*$/, "bind 127.0.0.1 ::1")
    end

    (etc/"valkey@7.2.6").install "valkey.conf"
    (etc/"valkey@7.2.6").install "sentinel.conf" => "valkey-sentinel.conf"
  end

  service do
    run [opt_bin/"valkey-server", etc/"valkey@7.2.6/valkey.conf"]
    keep_alive true
    error_log_path var/"log/valkey@7.2.6.log"
    log_path var/"log/valkey@7.2.6.log"
    working_dir var
  end

  test do
    assert_match "v=7.2.6", shell_output("#{bin}/valkey-server --version")
    system bin/"valkey-server", "--test-memory", "2"
    %w[run db/valkey@7.2.6 log].each { |p| assert_path_exists var/p, "#{var}/#{p} doesn't exist!" }
  end
end
