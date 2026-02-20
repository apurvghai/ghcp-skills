# Dataverse Plugin Analyzer

A GitHub Copilot CLI skill for analyzing Dataverse/Dynamics 365 plugin assemblies (.dll files) implementing the `IPlugin` interface against Microsoft's best practices.

## Installation

### From Plugin Marketplace

```bash
# Add the marketplace source
/plugin marketplace add apurvghai/dataverse-plugins-analyzer

# Install the analyzer skill
/plugin install dataverse-plugin-analyzer@dataverse-plugins-analyzer
```

### Manual Installation

**User-level:**
```powershell
# Windows
Copy-Item -Recurse .\dataverse-plugins-analyzer "$env:USERPROFILE\.copilot\plugins\"

# macOS/Linux
cp -r ./dataverse-plugins-analyzer ~/.copilot/plugins/
```

**Repository-level:**
Place the `skills` folder in your repository's `.github/copilot/` directory.

## Usage

Once installed, invoke the skill by asking Copilot to analyze your plugin:

```
> Analyze my Dataverse plugin at ./MyPlugin.dll for best practices
> Review this IPlugin implementation for compliance
> Check this plugin code against Dataverse best practices
```

## Best Practices Covered

| Rule ID | Best Practice | Severity |
|---------|--------------|----------|
| BP001 | Don't use batch request types (ExecuteMultiple/ExecuteTransaction) | Error |
| BP002 | Develop IPlugin implementations as stateless | Error |
| BP003 | Don't duplicate plug-in step registration | Warning |
| BP004 | Don't use parallel execution (Parallel.ForEach, etc.) | Error |
| BP005 | Implement all query types for PreOperation RetrieveMultiple | Warning |
| BP006 | Include filtering attributes with plug-in registration | Warning |
| BP007 | Limit registration for Retrieve and RetrieveMultiple | Warning |
| BP008 | Set KeepAlive to false for external HTTP calls | Warning |
| BP009 | Set Timeout for external calls | Warning |
| BP010 | Use InvalidPluginExecutionException for errors | Error |
| BP011 | Use ITracingService or [ILogger](https://learn.microsoft.com/en-us/dotnet/api/microsoft.xrm.sdk.plugintelemetry.ilogger?view=dataverse-sdk-latest) for logging | Warning |
| BP012 | Verify certificate dependencies for outbound calls | Info |
| BP013 | Write memory efficient code (specify columns) | Warning |

## Analyzing Compiled Assemblies

To analyze a compiled `.dll` file, you can use tools like:

### Using ILSpy (Recommended)
```powershell
# Install ILSpy CLI
dotnet tool install -g ilspycmd

# Decompile to C#
ilspycmd MyPlugin.dll -o ./decompiled
```

### Using dotnet-ildasm
```powershell
dotnet tool install -g dotnet-ildasm
dotnet ildasm MyPlugin.dll
```

Then provide the decompiled source to the analyzer.

## Example Output

```
## Plugin Analysis Report

**Assembly**: Contoso.Plugins.dll
**Classes Analyzed**: AccountPlugin, ContactPlugin

### Summary
- ✅ Passed: 8
- ⚠️ Warnings: 3
- ❌ Errors: 2

### Findings

#### ❌ BP004: Parallel Execution Detected
**Location**: AccountPlugin.cs, Line 45
**Issue**: Parallel.ForEach(), or Parallel.For() usage detected in plugin Execute method
**Recommendation**: Remove parallel execution; process items sequentially

#### ⚠️ BP011: Missing Tracing Service
**Location**: ContactPlugin.cs
**Issue**: No usage of ITracingService detected, or No ILogger implemented for application insights integration. 
**Recommendation**: Add ITracingService, or ILogger for logging support
```

## References

- [IPlugin Interface Documentation](https://learn.microsoft.com/en-us/dotnet/api/microsoft.xrm.sdk.iplugin)
- [Dataverse Plugin Best Practices](https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/)
- [Write a plug-in](https://learn.microsoft.com/en-us/power-apps/developer/data-platform/write-plug-in)

## License

MIT
