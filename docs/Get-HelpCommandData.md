# Get-HelpCommandData

Returns an object representation of the help of a function, cmdlet or script. Its ToMD method converts the help to Markdown.

## Parameters

### Parameter Set 1

- `[String]` **Name** _The name of a function or cmdlet._ Mandatory, ValueFromPipeline

### Parameter Set 2

- `[PSObject]` **HelpSource** _The output of Get-Help, for example for a script file._ Mandatory, ValueFromPipeline

## Examples

### Example 1

Converts the help of a command to Markdown.

```powershell
(Get-HelpCommandData Out-HelpDoc).ToMD()
```
### Example 2

Reads the help of a script.

```powershell
Get-Help ./build.ps1 | Get-HelpCommandData
```

## Links

- [Get-HelpModuleData](Get-HelpModuleData.md)
