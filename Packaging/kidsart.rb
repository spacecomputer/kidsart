cask "kidsart" do
  version "2.0.0"
  sha256 "bce0ac8ec74b718a1b8a82ae600d4cc84d1eb7f97e8288a9e94baeff88562990"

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
