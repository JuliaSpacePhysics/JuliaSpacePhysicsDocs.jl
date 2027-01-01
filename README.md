# JuliaSpacePhysicsDocs.jl

Shared Documenter helpers for JuliaSpacePhysics packages: generates `docs/src/index.md` from `README.md` (with evaluated code and checked links) and runs `makedocs`/`deploydocs`.

## Usage

Add to `docs/Project.toml` (requires Julia ≥ 1.11 for `[sources]`):

```toml
[deps]
JuliaSpacePhysicsDocs = "359b2faf-237c-407c-8eeb-6e785907d6fc"

[sources]
JuliaSpacePhysicsDocs = {url = "https://github.com/JuliaSpacePhysics/JuliaSpacePhysicsDocs.jl"}
```

In `docs/make.jl`:

```julia
using MyPackage
using JuliaSpacePhysicsDocs

build_docs(
    MyPackage;
    pages = [
        "Home" => "index.md",
        "API" => "api.md",
    ],
)
```

The README is the only source of the home page. By default its first Julia code block is evaluated, and each result is shown as a comment below its statement, so the block can still be copied and run:

```julia
using Pkg; Pkg.add("MyPackage")  # shown, not run
x = [1, 2]     # assignments show no result
sum(x)
#> 3
reverse(x);    # neither do statements ending in `;`
```

Pass `evaluate = n` to evaluate the first `n` blocks, `0` for none or `typemax(Int)` for all. An error fails the build. Printed output is not shown.

Add the generated files to `.gitignore`: `/docs/src/index.md`, and `/docs/src/index-*.png` if the evaluated code makes figures.
