# frozen_string_literal: true

require "fileutils"
require "pty"
require "timeout"
require "tmpdir"

RSpec.describe "bin/docker/boot" do
  let(:source_boot_path) { File.expand_path("../../bin/docker/boot", __dir__) }

  def run_boot_in_pty(dev_script:, send_ctrl_c:)
    Dir.mktmpdir do |tmpdir|
      bin_docker_dir = File.join(tmpdir, "bin", "docker")
      FileUtils.mkdir_p(bin_docker_dir)

      setup_path = File.join(bin_docker_dir, "setup")
      dev_path = File.join(tmpdir, "bin", "dev")
      boot_path = File.join(bin_docker_dir, "boot")
      ready_path = File.join(tmpdir, "dev_ready")

      File.write(setup_path, "#!/usr/bin/env bash\nexit 0\n")
      File.write(dev_path, "#!/usr/bin/env bash\nREADY_FILE=#{ready_path.inspect}\n#{dev_script}\n")

      boot_content = File.read(source_boot_path).sub(%r{\n/bin/bash\s*\z}, "\necho INTERACTIVE_SHELL_OPENED\n")
      File.write(boot_path, boot_content)

      FileUtils.chmod(0o755, [setup_path, dev_path, boot_path])

      output = +""
      status = nil

      PTY.spawn({ "OPERATING_SYSTEM" => "windows" }, boot_path, chdir: tmpdir) do |reader, writer, pid|
        if send_ctrl_c
          Timeout.timeout(5) { sleep 0.05 until File.exist?(ready_path) }
          writer.write("\x03")
          writer.flush
        end

        Timeout.timeout(10) do
          loop do
            output << reader.readpartial(1024)
          rescue EOFError, Errno::EIO
            break
          end
        end

        _, status = Process.wait2(pid)
      end

      [output, status.exitstatus]
    end
  end

  it "opens the interactive shell when the user presses Ctrl+C and bin/dev exits 130" do
    output, exit_code = run_boot_in_pty(
      dev_script: "trap 'exit 130' INT\ntouch \"$READY_FILE\"\nsleep 5",
      send_ctrl_c: true
    )

    expect(output).to include("INTERACTIVE_SHELL_OPENED")
    expect(exit_code).to eq(0)
  end

  it "propagates failure when bin/dev exits 130 without Ctrl+C" do
    output, exit_code = run_boot_in_pty(
      dev_script: "exit 130",
      send_ctrl_c: false
    )

    expect(output).to include("Development server failed with exit code 130.")
    expect(output).not_to include("INTERACTIVE_SHELL_OPENED")
    expect(exit_code).to eq(130)
  end

  it "opens the interactive shell when the user presses Ctrl+C and bin/dev exits 1" do
    output, exit_code = run_boot_in_pty(
      dev_script: "trap 'exit 1' INT\ntouch \"$READY_FILE\"\nsleep 5",
      send_ctrl_c: true
    )

    expect(output).to include("INTERACTIVE_SHELL_OPENED")
    expect(exit_code).to eq(0)
  end

  it "propagates failure when bin/dev exits 1 without Ctrl+C" do
    output, exit_code = run_boot_in_pty(
      dev_script: "exit 1",
      send_ctrl_c: false
    )

    expect(output).to include("Development server failed with exit code 1.")
    expect(output).not_to include("INTERACTIVE_SHELL_OPENED")
    expect(exit_code).to eq(1)
  end
end
