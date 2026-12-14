# Homebrew formula template for the Rafiq bridge. It installs the self-contained build from a GitHub
# Release, so the machine needs no JDK. The release workflow fills in the @...@ values from SHA256SUMS
# (scripts/render-homebrew-formula.sh) and attaches the result to the release as rafiq-bridge.rb.
# Copy that file to Formula/rafiq-bridge.rb in the tap repository. See packaging/homebrew/README.md.
class RafiqBridge < Formula
  desc "Bridge that lets the Rafiq app steer coding-agent sessions on your server"
  homepage "https://github.com/tatawurAI/rafiq"
  version "0.1.0"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/tatawurAI/rafiq/releases/download/v0.1.0/rafiq-bridge-0.1.0-macos-arm64.tar.gz"
      sha256 "2e0cdd38c906502d4ea376406735670aea68cb189f9de0246a7f8d34f11af073"
    end
    on_intel do
      url "https://github.com/tatawurAI/rafiq/releases/download/v0.1.0/rafiq-bridge-0.1.0-macos-x64.tar.gz"
      sha256 "5ae830f0291bb2fb1cb735fd83de34720e006cc299f0895b47496adcae1d2616"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/tatawurAI/rafiq/releases/download/v0.1.0/rafiq-bridge-0.1.0-linux-arm64.tar.gz"
      sha256 "898a63b9b7a17f0f25ae421f74b08adb27a579a1a3ca3da633a0642a656dcca1"
    end
    on_intel do
      url "https://github.com/tatawurAI/rafiq/releases/download/v0.1.0/rafiq-bridge-0.1.0-linux-x64.tar.gz"
      sha256 "f6ce5faad04cd3ff220f9e6efde1c05b96908a46db0c648f008c1782427cf306"
    end
  end

  def install
    # The whole folder (bin, lib, hooks, runtime) stays together. bin/rafiq-bridge follows symlinks to find it.
    libexec.install Dir["*"]
    bin.install_symlink libexec/"bin/rafiq-bridge"
  end

  # `brew services start rafiq-bridge`. The bridge reads its settings from the config file that
  # `rafiq-bridge setup` writes, so run setup first. Only PATH is set here: an environment variable beats the
  # file, and a data folder set here would differ from the one `rafiq-bridge pair` reads from the file.
  # Use this or `rafiq-bridge service install`, never both: two bridges would fight over one port.
  service do
    run [opt_bin/"rafiq-bridge"]
    keep_alive true
    environment_variables PATH: std_service_path_env
    log_path var/"log/rafiq-bridge.log"
    error_log_path var/"log/rafiq-bridge.log"
  end

  def caveats
    <<~EOS
      Rafiq also needs an ACP adapter for your agent. For Claude Code:
        npm install -g @agentclientprotocol/claude-agent-acp
      Then follow https://github.com/tatawurAI/rafiq/blob/v#{version}/docs/install.md
    EOS
  end

  test do
    port = free_port
    ENV["RAFIQ_PORT"] = port.to_s
    ENV["RAFIQ_DATA_DIR"] = (testpath/"data").to_s
    pid = spawn bin/"rafiq-bridge"
    begin
      sleep 10
      assert_match '"status":"ok"', shell_output("curl --silent http://127.0.0.1:#{port}/health")
    ensure
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
