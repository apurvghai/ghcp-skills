---
name: dataverse-plugin-analyzer
description: >
  Analyzes Dataverse/Dynamics 365 plugin assemblies (.dll files) implementing the IPlugin interface 
  for best practices compliance. USE THIS SKILL when the user asks to analyze a Dataverse plugin, 
  check plugin best practices, review IPlugin implementations, or audit plugin code quality.
  Trigger phrases include "analyze dataverse plugin", "check plugin best practices", 
  "review IPlugin implementation", "audit plugin assembly", "plugin code review".
license: MIT
---

# Dataverse Plugin Analyzer Skill

This skill analyzes .NET assemblies implementing the `Microsoft.Xrm.Sdk.IPlugin` interface for compliance with Microsoft's Dataverse plugin development best practices.

## How to Use

1. **Provide the assembly path**: Point to the .dll file containing the plugin implementation
2. **OR provide source code**: Share the C# source files implementing IPlugin
3. The analyzer will review the code against all documented best practices

## Analysis Workflow

When analyzing a plugin, follow these steps:

### Step 1: Identify Plugin Classes
- Find all classes implementing `IPlugin` interface
- Identify the `Execute(IServiceProvider serviceProvider)` method
- Note any base classes or inheritance hierarchy

### Step 2: Analyze Against Best Practices

Evaluate the plugin code against each of these Microsoft-documented best practices:

---

## Best Practice Rules

### 1. Don't Use Batch Request Types in Plug-ins
**Rule ID**: `BP001`
**Severity**: Error

**What to check:**
- Search for usage of `ExecuteMultipleRequest`
- Search for usage of `ExecuteTransactionRequest`

**Violation pattern:**
```csharp
// BAD - Don't use these in plugins
var multipleRequest = new ExecuteMultipleRequest();
var transactionRequest = new ExecuteTransactionRequest();
```

**Why**: These batch operations within plugin context can cause performance issues and unexpected behavior.

**Reference**: https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/do-not-use-batch-request-types

---

### 2. Develop IPlugin Implementations as Stateless
**Rule ID**: `BP002`
**Severity**: Error

**What to check:**
- Instance fields (non-static, non-readonly) that are modified during Execute
- Static fields that could cause thread-safety issues
- Any state stored at class level that changes between executions

**Violation patterns:**
```csharp
// BAD - Mutable instance state
public class MyPlugin : IPlugin
{
    private int counter = 0;  // VIOLATION
    private List<string> cache = new List<string>();  // VIOLATION
    
    public void Execute(IServiceProvider serviceProvider)
    {
        counter++;  // Thread-unsafe
        cache.Add("item");  // Thread-unsafe
    }
}
```

**Allowed patterns:**
```csharp
// GOOD - Readonly configuration from constructor
public class MyPlugin : IPlugin
{
    private readonly string _unsecureConfig;
    private readonly string _secureConfig;
    
    public MyPlugin(string unsecure, string secure)
    {
        _unsecureConfig = unsecure;
        _secureConfig = secure;
    }
}
```

**Why**: Plugin instances may be cached and reused across multiple requests from different threads.

**Reference**: https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/develop-iplugin-implementations-stateless

---

### 3. Don't Duplicate Plug-in Step Registration
**Rule ID**: `BP003`
**Severity**: Warning

**What to check:**
- Multiple registrations for the same message/entity/stage combination
- Review plugin registration configuration if available

**Note**: This is primarily a registration concern, not code analysis. Flag if multiple identical step registrations are detected.

**Why**: Duplicate registrations cause the plugin to fire multiple times on the same event.

**Reference**: https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/do-not-duplicate-plugin-step-registration

---

### 4. Don't Use Parallel Execution Within Plug-ins
**Rule ID**: `BP004`
**Severity**: Error

**What to check:**
- `Task.Run()`, `Task.Factory.StartNew()`
- `Parallel.For`, `Parallel.ForEach`, `Parallel.Invoke`
- `Thread` class usage
- `ThreadPool.QueueUserWorkItem`
- `.AsParallel()` PLINQ
- `async/await` with parallel execution

**Violation patterns:**
```csharp
// BAD - All of these are violations
Task.Run(() => DoWork());
Parallel.ForEach(items, item => Process(item));
new Thread(() => DoWork()).Start();
ThreadPool.QueueUserWorkItem(_ => DoWork());
items.AsParallel().Select(x => Process(x));
```

**Why**: Multi-threading within sandbox plugins is not supported and can cause unpredictable behavior.

**Reference**: https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/do-not-use-parallel-execution-in-plug-ins

---

### 5. Implement All Types of Queries for PreOperation RetrieveMultiple
**Rule ID**: `BP005`
**Severity**: Warning

**What to check:**
- If plugin is for PreOperation RetrieveMultiple stage
- Check handling of `QueryExpression`, `FetchExpression`, and `QueryByAttribute`

**Required pattern:**
```csharp
public void Execute(IServiceProvider serviceProvider)
{
    var context = (IPluginExecutionContext)serviceProvider.GetService(typeof(IPluginExecutionContext));
    
    if (context.InputParameters.Contains("Query"))
    {
        var query = context.InputParameters["Query"];
        
        if (query is QueryExpression queryExpression)
        {
            // Handle QueryExpression
        }
        else if (query is FetchExpression fetchExpression)
        {
            // Handle FetchExpression
        }
        else if (query is QueryByAttribute queryByAttribute)
        {
            // Handle QueryByAttribute
        }
    }
}
```

**Why**: Different applications use different query types; handling only one type leads to inconsistent behavior.

**Reference**: https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/implement-all-types-of-queries-when-filtering-results-using-preoperation-retrievemultiple

---

### 6. Include Filtering Attributes with Plug-in Registration
**Rule ID**: `BP006`
**Severity**: Warning

**What to check:**
- Update message plugins should have filtering attributes defined
- Check for broad event handlers without specific attribute filters

**Note**: This is primarily a registration concern. Warn if analyzing Update message plugins without visible filtering configuration.

**Why**: Without filtering attributes, the plugin executes on every update regardless of which fields changed.

**Reference**: https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/include-filtering-attributes-plugin-registration

---

### 7. Limit Registration for Retrieve and RetrieveMultiple Messages
**Rule ID**: `BP007`
**Severity**: Warning

**What to check:**
- Synchronous plugins on Retrieve or RetrieveMultiple messages
- Complex operations in these message handlers

**Performance concern indicators:**
- Database calls within Retrieve/RetrieveMultiple handlers
- External service calls
- Complex calculations or loops

**Why**: These messages are called frequently; synchronous plugins cause significant performance degradation.

**Reference**: https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/limit-registration-plugins-retrieve-retrievemultiple

---

### 8. Set KeepAlive to false for External HTTP Calls
**Rule ID**: `BP008`
**Severity**: Warning

**What to check:**
- HttpClient, WebRequest, HttpWebRequest usage
- Check if KeepAlive is explicitly set to false

**Required pattern:**
```csharp
// GOOD
var request = (HttpWebRequest)WebRequest.Create(url);
request.KeepAlive = false;

// OR with HttpClient
var handler = new HttpClientHandler();
var client = new HttpClient(handler);
client.DefaultRequestHeaders.ConnectionClose = true;
```

**Why**: KeepAlive connections can cause increased execution times in the sandbox environment.

**Reference**: https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/set-keepalive-false-interacting-external-hosts-plugin

---

### 9. Set Timeout for External Calls
**Rule ID**: `BP009`
**Severity**: Warning

**What to check:**
- External HTTP/web service calls
- Verify timeout is explicitly configured

**Required pattern:**
```csharp
// GOOD - Explicit timeout
var request = (HttpWebRequest)WebRequest.Create(url);
request.Timeout = 15000; // 15 seconds

// OR with HttpClient
var client = new HttpClient();
client.Timeout = TimeSpan.FromSeconds(15);
```

**Why**: Without timeouts, external calls can cause plugin execution to hang.

**Reference**: https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/set-timeout-for-external-calls-from-plug-ins

---

### 10. Use InvalidPluginExecutionException for Errors
**Rule ID**: `BP010`
**Severity**: Error

**What to check:**
- Exception handling patterns
- Ensure `InvalidPluginExecutionException` is used for user-facing errors

**Required pattern:**
```csharp
// GOOD - Use InvalidPluginExecutionException
try
{
    // Plugin logic
}
catch (Exception ex)
{
    throw new InvalidPluginExecutionException(
        "A business error occurred: " + ex.Message, ex);
}

// GOOD - Direct throw for business validation
if (!isValid)
{
    throw new InvalidPluginExecutionException(
        OperationStatus.Failed,
        "Validation failed: reason");
}
```

**Violation patterns:**
```csharp
// BAD - Don't throw generic exceptions to users
throw new Exception("Something went wrong");
throw new ApplicationException("Error");
```

**Why**: Only InvalidPluginExecutionException properly surfaces error messages to the user through Dataverse.

**Reference**: https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/use-invalidpluginexecutionexception-plugin-workflow-activities

---

### 11. Use ITracingService for Logging
**Rule ID**: `BP011`
**Severity**: Warning

**What to check:**
- Presence of ITracingService usage
- Debug/logging statements should use tracing service

**Required pattern:**
```csharp
public void Execute(IServiceProvider serviceProvider)
{
    var tracingService = (ITracingService)serviceProvider.GetService(typeof(ITracingService));
    
    tracingService.Trace("Plugin execution started");
    tracingService.Trace("Processing entity: {0}", entityName);
    // ... plugin logic
    tracingService.Trace("Plugin execution completed");
}
```

**Violation patterns:**
```csharp
// BAD - Don't use these for logging
Console.WriteLine("Debug message");
Debug.WriteLine("Debug message");
System.Diagnostics.Trace.WriteLine("message");
```

**Why**: ITracingService integrates with Dataverse's built-in tracing and is essential for debugging production issues.

**Reference**: https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/use-itracingservice-plugins

---

### 12. Verify Certificate Dependencies for Outbound Calls
**Rule ID**: `BP012`
**Severity**: Info

**What to check:**
- External HTTPS calls
- Custom certificate validation callbacks

**Note**: Flag any external HTTPS calls and remind to verify certificate chain validity.

**Warning indicators:**
```csharp
// DANGEROUS - Disabling certificate validation
ServicePointManager.ServerCertificateValidationCallback = 
    (sender, cert, chain, errors) => true;  // VIOLATION - Never do this
```

**Why**: Invalid certificate chains will cause plugin failures in the sandbox environment.

**Reference**: https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/verify-certification-dependencies

---

### 13. Write Memory Efficient Code
**Rule ID**: `BP013`
**Severity**: Warning

**What to check:**
- RetrieveMultiple without column specification (retrieving all columns)
- Large data sets loaded into memory
- Missing `ColumnSet` specification
- `ColumnSet(true)` usage (all columns)

**Violation patterns:**
```csharp
// BAD - Retrieves all columns
var entity = service.Retrieve("account", id, new ColumnSet(true));

// BAD - No column specification
var query = new QueryExpression("contact");
// Missing: query.ColumnSet = new ColumnSet("firstname", "lastname");
```

**Required pattern:**
```csharp
// GOOD - Retrieve only needed columns
var entity = service.Retrieve("account", id, 
    new ColumnSet("name", "accountnumber", "primarycontactid"));

// GOOD - Specify columns in query
var query = new QueryExpression("contact")
{
    ColumnSet = new ColumnSet("firstname", "lastname", "emailaddress1")
};
```

**Why**: Retrieving unnecessary data consumes memory and increases execution time.

**Reference**: https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/

---

## Output Format

When reporting analysis results, use this format:

```
## Plugin Analysis Report

**Assembly**: [assembly name or file path]
**Classes Analyzed**: [list of IPlugin implementations found]

### Summary
- ✅ Passed: [count]
- ⚠️ Warnings: [count]  
- ❌ Errors: [count]
- ℹ️ Info: [count]

### Findings

#### ❌ BP002: Stateless Implementation Violation
**Location**: MyPlugin.cs, Line 15
**Issue**: Mutable instance field `_counter` modified during Execute
**Recommendation**: Move state to local variables within Execute method

#### ⚠️ BP011: Missing Tracing Service
**Location**: MyPlugin.cs
**Issue**: No usage of ITracingService detected
**Recommendation**: Add ITracingService for logging and debugging support

[Continue for each finding...]

### Recommendations
1. [Prioritized list of fixes]
2. [...]
```

## Additional Analysis Capabilities

When provided with source code, also check for:

1. **Proper service resolution pattern**:
```csharp
var context = (IPluginExecutionContext)serviceProvider.GetService(typeof(IPluginExecutionContext));
var factory = (IOrganizationServiceFactory)serviceProvider.GetService(typeof(IOrganizationServiceFactory));
var service = factory.CreateOrganizationService(context.UserId);
```

2. **Proper null checking** on context and services

3. **Depth checking** to prevent infinite loops:
```csharp
if (context.Depth > 1) return;
```

4. **Pre/Post Images usage** appropriateness

5. **Transaction handling** awareness

## References

- [IPlugin Interface](https://learn.microsoft.com/en-us/dotnet/api/microsoft.xrm.sdk.iplugin)
- [Plugin Development Best Practices](https://learn.microsoft.com/en-us/power-apps/developer/data-platform/best-practices/business-logic/)
- [Write a plug-in](https://learn.microsoft.com/en-us/power-apps/developer/data-platform/write-plug-in)
- [Debug a plug-in](https://learn.microsoft.com/en-us/power-apps/developer/data-platform/debug-plug-in)
