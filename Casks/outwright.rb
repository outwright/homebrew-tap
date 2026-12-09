cask "outwright" do
  version "0.3.0"
  sha256 "9882c204d5cf42f2eabe88ea1ce0a8a8b9171b62cb140ac4039f8a6d8a916202"

  url "https://github.com/outwright/outwright-apple/releases/download/v#{version}/Outwright-#{version}.pkg"
  name "Outwright"
  desc "Mail, calendar and contacts app"
  homepage "https://outwright.app/mac"

  depends_on macos: ">= :tahoe"

  pkg "Outwright-#{version}.pkg"
  binary "#{appdir}/Outwright.app/Contents/Helpers/outwright"

  postflight do
    system_command "/usr/bin/open", args: ["#{appdir}/Outwright.app"]
  end

  # The app, when this user runs it, quits first, so it does not start the daemon again (asked by
  # its bundle id only when running, so it is never launched; a refusal is said, and brew's quit
  # below asks again). The daemon then finishes its jobs, for at most the two minutes a question
  # to the owner waits, and is stopped. An upgrade opens the new app again (postflight).
  # launchctl removes the login item the older Outwright Agent registered. The installer's
  # receipt (app.outwright.outwright.pkg, scripts/agent-notarize.sh) removes the app's files.
  uninstall early_script: {
              executable:   "/bin/sh",
              args:         ["-c", 'o=$0; if /usr/bin/pgrep -xqU "$(id -u)" Outwright; then /usr/bin/osascript -e "tell application id \"app.outwright.outwright\" to quit" >/dev/null 2>&1 || echo "Outwright did not quit; going on, brew asks it again"; fi; "$o" daemon stop --when-done; i=0; while [ $i -lt 120 ] && "$o" daemon status >/dev/null 2>&1; do sleep 1; i=$((i+1)); done; if "$o" daemon status >/dev/null 2>&1; then "$o" daemon stop --force; fi', "#{appdir}/Outwright.app/Contents/Helpers/outwright"],
              must_succeed: false,
            },
            launchctl:    "app.outwright.daemon",
            quit:         "app.outwright.outwright",
            pkgutil:      "app.outwright.outwright.pkg",
            delete:       "#{appdir}/Outwright.app"

  # The passwords and keys the daemon keeps go too: only the daemon, signed with its keychain
  # access group, can delete them, so it is asked (the owner says yes in the system's alert) while
  # the app is still there, Homebrew running zap's early_script with the uninstall's, before the
  # app is removed. Then it is stopped again.
  zap early_script: {
        executable:   "/bin/sh",
        args:         ["-c", 'o=$0; "$o" daemon forget; "$o" daemon stop --force', "#{appdir}/Outwright.app/Contents/Helpers/outwright"],
        must_succeed: false,
      },
      trash:        [
        "~/Library/Application Support/Outwright",
        "~/Library/Application Support/app.outwright.outwright",
        "~/Library/Preferences/app.outwright.outwright.plist",
        "~/Library/Saved Application State/app.outwright.outwright.savedState",
      ]
end
