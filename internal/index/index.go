// Package index makes index.yaml (for programs) and index.md (for people)
// from the project.yaml of each project in an xvokedir/ directory.
package index

const (
	YAMLFile     = "index.yaml"
	MarkdownFile = "index.md"
)

// Entry is one project in the index.
type Entry struct {
	Name        string
	Description string
	Root        string
	Tags        []string
}
