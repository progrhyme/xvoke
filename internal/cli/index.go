package cli

import (
	"errors"
	"flag"
	"fmt"
	"io"

	"github.com/progrhyme/xvoke/internal/index"
)

const indexSubcommand = "generate"

func indexCommand() command {
	return command{
		Name: "index",
		Summary: "Make index.yaml and index.md in an xvokedir/ directory, from the project.yaml of each project. " +
			"The exit status is 0 if the files are written, 1 if a project.yaml is invalid (nothing is written), and 2 if the command could not run.",
		Usage: "xvoke index " + indexSubcommand + " <xvokedir>",
		Run:   runIndex,
	}
}

type invalidOutput struct {
	Path     string             `json:"path"`
	Errors   []diagnosticOutput `json:"errors"`
	Warnings []diagnosticOutput `json:"warnings"`
}

type indexOutput struct {
	Files    []string        `json:"files"`
	Projects []string        `json:"projects"`
	Invalid  []invalidOutput `json:"invalid"`
}

func runIndex(args []string, e env) int {
	if len(args) == 0 || args[0] != indexSubcommand {
		return e.fail("index takes the subcommand " + indexSubcommand + "; " + hint)
	}
	flags := flag.NewFlagSet("index "+indexSubcommand, flag.ContinueOnError)
	flags.SetOutput(io.Discard)
	if err := flags.Parse(args[1:]); err != nil {
		if errors.Is(err, flag.ErrHelp) { // "-help", which the flag package takes as a request for help
			return e.printCommandHelp(indexCommand())
		}
		return e.fail(fmt.Sprintf("%v; %s", err, hint))
	}
	if flags.NArg() != 1 {
		return e.fail("index " + indexSubcommand + " takes one argument: the path of the xvokedir/ directory; " + hint)
	}

	out, err := index.Generate(flags.Arg(0))
	if err != nil {
		return e.fail(fmt.Sprintf("cannot generate the index: %v", err))
	}

	body := indexOutput{
		Files:    nonNil(out.Files),
		Projects: nonNil(out.Projects),
		Invalid:  toInvalidOutputs(out.Invalid),
	}
	status := exitOK
	if len(out.Invalid) > 0 {
		status = exitInvalid
	}
	return e.print(body, status)
}

// nonNil returns s, or an empty slice for nil, so that the output has an array.
func nonNil(s []string) []string {
	if s == nil {
		return []string{}
	}
	return s
}

func toInvalidOutputs(invalid []index.InvalidProject) []invalidOutput {
	out := make([]invalidOutput, len(invalid))
	for i, inv := range invalid {
		out[i] = invalidOutput{
			Path:     inv.Path,
			Errors:   toDiagnosticOutputs(inv.Result.Errors),
			Warnings: toDiagnosticOutputs(inv.Result.Warnings),
		}
	}
	return out
}
