package index

import (
	"fmt"
	"os"
	"path/filepath"
)

// Result is what Generate returns.
type Result struct {
	// Files are the paths of the files that were written. It is empty when Invalid is not.
	Files []string
	// Projects are the names of the projects in the index, in the order of the index.
	Projects []string
	// Invalid are the project.yaml files that failed the validation. When there are any, nothing is written.
	Invalid []InvalidProject
}

type outputFile struct {
	name    string
	content []byte
}

// Generate makes index.yaml and index.md in dir, from the project.yaml in each directory of dir.
// When any project.yaml is invalid, it writes nothing, so that the index never lacks a project.
// Any other failure returns an error. The files are replaced only after all of them are written,
// so that a failure to write leaves the index as it was.
func Generate(dir string) (*Result, error) {
	entries, invalid, err := Load(dir)
	if err != nil {
		return nil, err
	}
	if len(invalid) > 0 {
		return &Result{Invalid: invalid}, nil
	}

	yamlContent, err := RenderYAML(entries)
	if err != nil {
		return nil, err
	}
	files := []outputFile{
		{YAMLFile, yamlContent},
		{MarkdownFile, RenderMarkdown(entries)},
	}

	staged := make([]string, 0, len(files))
	// After a rename, the temporary file no longer exists, and the removal does nothing.
	defer func() {
		for _, name := range staged {
			_ = os.Remove(name)
		}
	}()
	for _, f := range files {
		name, err := writeTemp(filepath.Join(dir, f.name), f.content)
		if err != nil {
			return nil, err
		}
		staged = append(staged, name)
	}

	out := &Result{}
	for _, e := range entries {
		out.Projects = append(out.Projects, e.Name)
	}
	for i, f := range files {
		path := filepath.Join(dir, f.name)
		if err := os.Rename(staged[i], path); err != nil {
			return nil, fmt.Errorf("replace %s: %w", path, err)
		}
		out.Files = append(out.Files, path)
	}
	return out, nil
}

// writeTemp writes content to a new temporary file in the directory of path, and returns its name.
func writeTemp(path string, content []byte) (string, error) {
	tmp, err := os.CreateTemp(filepath.Dir(path), "."+filepath.Base(path)+".*")
	if err != nil {
		return "", fmt.Errorf("create a temporary file for %s: %w", path, err)
	}
	name := tmp.Name()
	if err := fill(tmp, content); err != nil {
		_ = os.Remove(name)
		return "", fmt.Errorf("write %s: %w", name, err)
	}
	return name, nil
}

// fill writes content to f, and closes it. The file is made readable by everyone,
// because CreateTemp makes it readable only by its owner, and the index is a file to share.
func fill(f *os.File, content []byte) error {
	if _, err := f.Write(content); err != nil {
		_ = f.Close()
		return err
	}
	if err := f.Close(); err != nil {
		return err
	}
	return os.Chmod(f.Name(), 0o644)
}
