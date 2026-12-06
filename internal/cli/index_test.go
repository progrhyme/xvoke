package cli_test

import (
	"errors"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func projectsDir(t *testing.T, names ...string) string {
	t.Helper()
	dir := filepath.Join(t.TempDir(), "projects")
	for _, name := range names {
		projectDir := filepath.Join(dir, name)
		if err := os.MkdirAll(projectDir, 0o755); err != nil {
			t.Fatal(err)
		}
		src := "name: " + name + "\nroot: ~/repos/" + name + "\ndefault_branch: main\ntags: [go]\n"
		if err := os.WriteFile(filepath.Join(projectDir, "project.yaml"), []byte(src), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	return dir
}

func stringList(t *testing.T, doc map[string]any, key string) []string {
	t.Helper()
	list, ok := doc[key].([]any)
	if !ok {
		t.Fatalf("%s is not an array: %v", key, doc[key])
	}
	out := make([]string, len(list))
	for i, v := range list {
		out[i], _ = v.(string)
	}
	return out
}

func TestIndexGenerate(t *testing.T) {
	dir := projectsDir(t, "web", "app")
	r := run(t, "index", "generate", dir)
	r.wantStatus(t, 0)
	doc := r.decode(t)

	files := stringList(t, doc, "files")
	wantFiles := []string{filepath.Join(dir, "index.yaml"), filepath.Join(dir, "index.md")}
	if strings.Join(files, "\n") != strings.Join(wantFiles, "\n") {
		t.Errorf("files = %v, want %v", files, wantFiles)
	}
	if projects := stringList(t, doc, "projects"); strings.Join(projects, ",") != "app,web" {
		t.Errorf("projects = %v, want [app web]", projects)
	}
	if invalid := stringList(t, doc, "invalid"); len(invalid) != 0 {
		t.Errorf("invalid = %v, want none", invalid)
	}
	for _, path := range files {
		if _, err := os.Stat(path); err != nil {
			t.Errorf("%v", err)
		}
	}
}

func TestIndexGenerateInvalidProject(t *testing.T) {
	dir := projectsDir(t, "app")
	broken := filepath.Join(dir, "broken")
	if err := os.MkdirAll(broken, 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(broken, "project.yaml"), []byte("name: broken\n"), 0o644); err != nil {
		t.Fatal(err)
	}

	r := run(t, "index", "generate", dir)
	r.wantStatus(t, 1)
	doc := r.decode(t)
	if files := stringList(t, doc, "files"); len(files) != 0 {
		t.Errorf("files = %v, want none", files)
	}
	invalid, _ := doc["invalid"].([]any)
	if len(invalid) != 1 {
		t.Fatalf("invalid = %v, want one project", doc["invalid"])
	}
	first, _ := invalid[0].(map[string]any)
	if first["path"] != filepath.Join(broken, "project.yaml") {
		t.Errorf("path = %v", first["path"])
	}
	if errs, _ := first["errors"].([]any); len(errs) == 0 {
		t.Errorf("the invalid project has no errors: %v", first)
	}
	if _, err := os.Stat(filepath.Join(dir, "index.yaml")); !errors.Is(err, fs.ErrNotExist) {
		t.Errorf("index.yaml was written (err = %v)", err)
	}
}

func TestIndexGenerateUsageErrors(t *testing.T) {
	dir := projectsDir(t, "app")
	tests := []struct {
		name string
		args []string
		want string
	}{
		{name: "no subcommand", args: []string{"index"}, want: "subcommand generate"},
		{name: "unknown subcommand", args: []string{"index", "make", dir}, want: "subcommand generate"},
		{name: "no directory", args: []string{"index", "generate"}, want: "one argument"},
		{name: "two directories", args: []string{"index", "generate", dir, dir}, want: "one argument"},
		{name: "unknown flag", args: []string{"index", "generate", "--out", dir}, want: "flag provided but not defined"},
		{name: "directory does not exist", args: []string{"index", "generate", filepath.Join(dir, "none")}, want: "cannot generate the index"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			r := run(t, tt.args...)
			r.wantStatus(t, 2)
			if msg := r.errorMessage(t); !strings.Contains(msg, tt.want) {
				t.Errorf("message = %q, want it to contain %q", msg, tt.want)
			}
		})
	}
}
