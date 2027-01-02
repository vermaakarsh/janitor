# Always points to a published release, never to the code beside it. RELEASING.md says when it changes.
class Janitor < Formula
  desc "Clear disk space that coding tools and AI agents leave behind"
  homepage "https://github.com/vermaakarsh/janitor"
  url "https://github.com/vermaakarsh/janitor/archive/refs/tags/v0.9.1.tar.gz"
  sha256 "b51b93a58c8e159763b8d6f183745afcdb98659b27a485f3db3ea20cd2ca1e9b"
  license "MIT"

  depends_on :macos

  def install
    bin.install "janitor"
    generate_completions_from_executable(bin/"janitor", "completions", shells: [:bash, :zsh])
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/janitor --version")

    # HOME is a throwaway folder here.
    old = testpath/"Library/Caches/some-app-updater"
    old.mkpath
    touch old, mtime: Time.new(2020)
    assert_match "some-app-updater", shell_output("#{bin}/janitor list updaters")
    system bin/"janitor", "clean", "--yes", "updaters"
    refute_path_exists old
    assert_match "some-app-updater", shell_output("#{bin}/janitor log 1")
  end
end
