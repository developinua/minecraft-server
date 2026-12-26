// Opens the connection window for Nazar's Minecraft Server in Terminal.
package main

import (
	_ "embed"
	"os"
	"os/exec"
	"path/filepath"
)

//go:embed join.command
var script []byte

func run() error {
	home, err := os.UserHomeDir()
	if err != nil {
		return err
	}
	dir := filepath.Join(home, "Library", "Application Support", "MinecraftJoin")
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return err
	}
	file := filepath.Join(dir, "join.command")
	if err := os.WriteFile(file, script, 0o755); err != nil {
		return err
	}
	// WriteFile keeps the old mode of a file that already exists.
	if err := os.Chmod(file, 0o755); err != nil {
		return err
	}
	return exec.Command("open", "-a", "Terminal", file).Run()
}

func main() {
	if err := run(); err != nil {
		exec.Command("osascript", "-e", `display alert "Nazar's Minecraft Server could not open" message "Send Nazar a photo of this message."`).Run()
		os.Exit(1)
	}
}
