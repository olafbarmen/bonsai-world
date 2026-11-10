tell application "Terminal"
	activate
	do script "cd '/Users/olafbarmen/Developer/Falo Universe/Bonsai Hub' && ./Scripts/archive_ios_xcode26.sh; echo EXIT:$?; read -r -p 'Press Enter...'"
end tell
