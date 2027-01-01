# JuliaSpacePhysicsDocs.jl

Shared Documenter helpers for JuliaSpacePhysics packages: generates `docs/src/index.md` from `README.md` (with Quickstart evaluation and checked link rewriting) and runs `makedocs`/`deploydocs`.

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
