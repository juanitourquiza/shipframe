# .NET Project Pack

Optional ShipFrame guidance for .NET applications and libraries (ASP.NET Core, workers, class libraries). Repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `*.sln`/`*.slnx`, `*.csproj`/`*.fsproj`/`*.vbproj`, `global.json` (SDK pin), `Directory.Build.props`, `Directory.Packages.props` (central package management).
- Target frameworks from `<TargetFramework(s)>`; exact package versions from `packages.lock.json` when lock mode is enabled.
- App type: ASP.NET Core (`Microsoft.NET.Sdk.Web`), Blazor, worker services, MAUI; ORM (EF Core, Dapper).

## Commands

- Check CI workflows, `build.ps1`/`build.sh`, Cake/Nuke scripts, and the README first.
- Typical baselines: `dotnet restore`, `dotnet build`, `dotnet test`, `dotnet format --verify-no-changes`; respect the SDK in `global.json`.
- EF Core migrations (`dotnet ef migrations ...`) only when the repo uses them and against a safe database.

## Review focus

- Authorization attributes/policies on controllers and minimal API endpoints; `[AllowAnonymous]` usage justified.
- Model validation, over-posting (bind DTOs, not entities), and antiforgery for cookie-authenticated forms.
- EF Core: raw SQL via `FromSql` interpolation (parameterized) not `FromSqlRaw` with concatenation; N+1 and tracking costs.
- Async all the way: no `.Result`/`.Wait()` deadlocks, `CancellationToken` propagation, `IDisposable`/`IAsyncDisposable` handled.
- DI lifetimes: no scoped services captured by singletons.
- Secrets via user-secrets/environment/key vaults, not `appsettings*.json`; nullable warnings not suppressed blindly.

## Release/verify

- Local proof: build with warnings reviewed, tests, format check, and publish (`dotnet publish -c Release`) succeeds.
- Deployed proof: health checks endpoint, migrations applied, affected endpoints/jobs working in the target environment.
- Report local and deployed evidence separately.

## Docs

- https://learn.microsoft.com/dotnet/ and https://learn.microsoft.com/aspnet/core/
- https://learn.microsoft.com/ef/core/ and the API browser https://learn.microsoft.com/dotnet/api/
- Use `live-docs` with the target framework and package versions.
