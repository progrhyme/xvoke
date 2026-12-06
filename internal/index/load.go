package index

import (
	"errors"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"

	"go.yaml.in/yaml/v4"

	"github.com/progrhyme/xvoke/internal/validate"
)

const projectFile = "project.yaml"

// InvalidProject is a project.yaml that failed the validation.
type InvalidProject struct {
	Path   string
	Result *validate.Result
}

// projectYAML is the part of a project.yaml that the index uses.
type projectYAML struct {
	Name        string   `yaml:"name"`
	Description string   `yaml:"description"`
	Root        string   `yaml:"root"`
	Tags        []string `yaml:"tags"`
}

// Load reads the project.yaml in each directory of dir, in the order of the names of the directories.
// A directory without a project.yaml, and a file in dir, are skipped.
// A project.yaml that fails the validation comes back in the second value, and not in the first.
// Any other failure returns an error.
func Load(dir string) ([]Entry, []InvalidProject, error) {
	items, err := os.ReadDir(dir)
	if err != nil {
		return nil, nil, fmt.Errorf("read the directory: %w", err)
	}

	var entries []Entry
	var invalid []InvalidProject
	for _, item := range items {
		// os.Stat follows a symbolic link, so a link to a directory counts as a directory.
		info, err := os.Stat(filepath.Join(dir, item.Name()))
		if errors.Is(err, fs.ErrNotExist) { // a link to nothing
			continue
		}
		if err != nil {
			return nil, nil, fmt.Errorf("stat: %w", err)
		}
		if !info.IsDir() {
			continue
		}

		path := filepath.Join(dir, item.Name(), projectFile)
		src, err := os.ReadFile(path)
		if errors.Is(err, fs.ErrNotExist) {
			continue
		}
		if err != nil {
			return nil, nil, fmt.Errorf("read the file: %w", err)
		}

		res, err := validate.Validate(path, src)
		if err != nil {
			return nil, nil, fmt.Errorf("validate %s: %w", path, err)
		}
		if !res.Valid() {
			invalid = append(invalid, InvalidProject{Path: path, Result: res})
			continue
		}

		var p projectYAML
		if err := yaml.Unmarshal(src, &p); err != nil {
			return nil, nil, fmt.Errorf("parse %s: %w", path, err)
		}
		// The conversion fails to compile when the fields of the two types differ.
		entries = append(entries, Entry(p))
	}
	return entries, invalid, nil
}
