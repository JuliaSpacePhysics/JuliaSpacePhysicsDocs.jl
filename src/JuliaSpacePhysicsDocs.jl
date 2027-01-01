module JuliaSpacePhysicsDocs

using Documenter

export prepare_readme_index, build_docs

function _github_slug(heading)
    s = lowercase(replace(strip(heading), r"[^A-Za-z0-9 \-]" => ""))
    return replace(s, r" +" => "-")
end

function _rewrite_readme_links(readme, src_dir, blob_base)
    readme = replace(readme, r"\]\(docs/src/([^)#]+\.md)#([^)]+)\)" => function (m)
        page, slug = match(r"\]\(docs/src/([^)#]+\.md)#([^)]+)\)", m).captures
        path = joinpath(src_dir, page)
        isfile(path) || error("README link target does not exist: docs/src/$page")
        for line in eachline(path)
            hm = match(r"^#+\s+(.+)$", line)
            if !isnothing(hm) && _github_slug(hm[1]) == slug
                return "](@ref \"$(strip(hm[1]))\")"
            end
        end
        error("README link fragment #$slug not found in docs/src/$page")
    end)
    return replace(
        readme,
        "](docs/src/" => "](",
        "](test/" => "]($blob_base/test/",
        "](src/" => "]($blob_base/src/",
    )
end

"Generate `docs/src/index.md` from `README.md` with link rewriting and optional Quickstart evaluation (`:example`, `:repl`, or `nothing`)."
function prepare_readme_index(
    mod::Module;
    root = pkgdir(mod),
    repo = "JuliaSpacePhysics/$(nameof(mod)).jl",
    quickstart = :example,
)
    name = nameof(mod)
    src_dir = joinpath(root, "docs", "src")
    readme = read(joinpath(root, "README.md"), String)
    if !isnothing(quickstart)
        qs = r"(?<=\n)(## Quick\s*start\n[^`]*)```julia\n"i
        occursin(qs, readme) || error("README.md has no Quickstart block to evaluate")
        readme = replace(readme, qs => SubstitutionString("\\1```@$(quickstart) quickstart\n"))
        readme = replace(readme, "using Pkg; Pkg.add(\"$name\")\n" => ""; count = 1)
    end
    readme = _rewrite_readme_links(readme, src_dir, "https://github.com/$repo/blob/main")
    out = joinpath(src_dir, "index.md")
    write(out, "```@meta\nEditURL = \"../../README.md\"\n```\n\n", readme)
    return out
end

"Run `prepare_readme_index`, `makedocs`, and `deploydocs`; extra `kwargs...` forward to `makedocs`."
function build_docs(
    mod::Module;
    pages,
    repo = "JuliaSpacePhysics/$(nameof(mod)).jl",
    quickstart = :example,
    kwargs...,
)
    DocMeta.setdocmeta!(mod, :DocTestSetup, :(using $(nameof(mod))); recursive = true)
    prepare_readme_index(mod; repo, quickstart)
    makedocs(;
        modules = [mod],
        sitename = "$(nameof(mod)).jl",
        format = Documenter.HTML(),
        pages,
        kwargs...,
    )
    deploydocs(; repo = "github.com/$repo", push_preview = true)
    return nothing
end

end
