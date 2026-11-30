class ValkeyAT724 < Formula
  desc "High-performance data structure server that primarily serves key/value workloads"
  homepage "https://valkey.io"
  url "https://github.com/valkey-io/valkey/archive/refs/tags/7.2.4.tar.gz"
  sha256 "f53e4edc560dcb4ef2ec9c63ad7ef2e55ec76b3a8079c98e967efd50dd223170"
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
    %w[run db/valkey@7.2.4 log].each { |p| (var/p).mkpath }

    # Valkey 7.2.4 still ships `redis.conf` with Redis' default paths
    inreplace "redis.conf" do |s|
      s.gsub! "/var/run/redis_6379.pid", var/"run/valkey@7.2.4.pid"
      s.gsub! "dir ./", "dir #{var}/db/valkey@7.2.4/"
      s.sub!(/^bind .*$/, "bind 127.0.0.1 ::1")
    end

    (etc/"valkey@7.2.4").install "redis.conf" => "valkey.conf"
    (etc/"valkey@7.2.4").install "sentinel.conf" => "valkey-sentinel.conf"
  end

  service do
    run [opt_bin/"redis-server", etc/"valkey@7.2.4/valkey.conf"]
    keep_alive true
    error_log_path var/"log/valkey@7.2.4.log"
    log_path var/"log/valkey@7.2.4.log"
    working_dir var
  end

  test do
    assert_match "v=7.2.4", shell_output("#{bin}/redis-server --version")
    system bin/"redis-server", "--test-memory", "2"
    %w[run db/valkey@7.2.4 log].each { |p| assert_path_exists var/p, "#{var}/#{p} doesn't exist!" }
  end
end
