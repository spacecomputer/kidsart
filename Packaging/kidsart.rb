cask "kidsart" do
  version "2.0.0"
  sha256 :no_check # Replace with SHA-256 of published GitHub Release KidsArt-2.0.0.dmg

  url "https://github.com/kidsart-oss/kidsart/releases/download/v#{version}/KidsArt-#{version}.dmg"
  name "KidsArt"
  desc "Free, open-source, clean-room native macOS tribute to classic 1990s Kid Pix & Kid Pix Studio"
  homepage "https://github.com/kidsart-oss/kidsart"

  depends_on macos: ">= :sequoia"

  app "KidsArt.app"

  zap trash: [
    "~/Library/Application Support/KidsArt",
    "~/Library/Preferences/org.kidsart.macos.plist",
    "~/Pictures/KidsArt Autosave",
    "~/Pictures/KidsArt Gallery",
  ]
end
