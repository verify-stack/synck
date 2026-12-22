# synck
Easy to use tool for syncing external files to older versions of ROBLOX.

## Who is this for?
This if for people who:
* Code in ROBLOX revivals like Hexagon
* Need a basic, fast, extensible, tool for syncing

It's a very niche use case, use ROJO otherwise as it has a lot more support for said things.

## How do I use it?
Create a new project like so:
`synck new:project`

To serve start with this:
`synck serve project.json`

To add a package from the default repository do:
`synck add:package mike/utils`

> [!WARNING]
> Note repositories only work if you use `http`. `https` WILL not work at all.
If you want to another repository (that follows the synck API), define a package source as a flag or one of the repositories in `synck.json`:
`synck add:package mike/utils --source http://different.repo`
```json
{
    "package": {
        "repositories": [
            "http://different.repo"
        ]
    },
    "tools": {}
}
```

Whenever you have a setup with a program like `darklua`, you need an out folder. synck can do this easily, just configure `project.json`.
```json
{
    "map": {...},
    "source": "./out",
    "tools": [
        "darklua process src out"
    ]
}
```
Now before the data gets updated and served, darklua runs.

Want to create a library? Well just do it like this:
`synck new:library my-library`

To publish to your repository (if it isn't read-only), just publish:
`synck publish:library`

Your library data is stored in `synck-library.json`
```json
{
    "name": "my-library",
    "author": "mike",
    "version": "v2026.1221",
    "license": "MIT"
}
```
Common settings are stored in `project.json`.

That is how easy `synck` is, just two commands to start a project.