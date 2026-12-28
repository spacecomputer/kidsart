cask "kidsart" do
  version "2.0.0"
  sha256 "88b874a7ff6aafa5281f3cc730f1d26ab690249ddd856bbd43a8ef3d426e707a"

  url "https://github.com/spacecomputer/kidsart/releases/download/v#{version}/KidsArt-#{version}.dmg"
  name "KidsArt"
  desc "Free, open-source, clean-room native macOS tribute to classic 1990s Kid Pix & Kid Pix Studio"
  homepage "https://github.com/spacecomputer/kidsart"

  depends_on macos: ">= :sequoia"

  app "KidsArt.app"

  zap trash: [
    "~/Library/Application Support/KidsArt",
    "~/Library/Preferences/org.kidsart.macos.plist",
    "~/Pictures/KidsArt Autosave",
    "~/Pictures/KidsArt Gallery",
  ]
end
