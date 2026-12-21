---
name: go-conventions
description: Go coding conventions and preferred stack - project layout, config (koanf), CLI (urfave/cli), telemetry (slog, OpenTelemetry), web (echo v5), Postgres (pgx), Redis tests (miniredis), testing (testify, mockery), linting, Makefile and Dockerfile. Use when creating a Go project, or writing, editing, refactoring or reviewing Go code (.go files, go.mod).
---

# Go conventions

The stack below is for new projects and new components. In an existing project,
don't swap out a library or restructure code unless asked.

## Versions

- Use the latest stable Go release: `curl -s 'https://go.dev/VERSION?m=text'`.
- Use the latest stable tag of every package. Never rely on remembered versions
  and never write `@latest` in commands, Makefiles or CI. Look the tag up, then
  pin it:

  ```sh
  go list -m -versions -f '{{join .Versions "\n"}}' github.com/labstack/echo/v5 | grep -v '[-]' | tail -n 1
  go get github.com/labstack/echo/v5@vX.Y.Z
  ```

- Tags with a `-` suffix (`-rc.1`, `-beta`) are not stable. A new major version
  has a different module path (`/v2`, `/v3`), so check that a newer one doesn't
  exist.

## Layout

```
main.go              # signal context, runs the root command, sets the exit code
internal/cmd/        # root.go plus one file per child command; no top-level cmd/
internal/config/
internal/telemetry/  # logger.go, tracing.go, metrics.go
internal/mocks/      # generated, every mock lives here
```

Avoid packages named `util`, `common` or `helpers`.

## Stack

| Need | Use |
| --- | --- |
| Config | `github.com/knadh/koanf/v2` with its `file`, `env/v2` and `structs` providers |
| CLI | `github.com/urfave/cli/v3` |
| Logging | `log/slog` |
| Tracing and metrics | OpenTelemetry, `go.opentelemetry.io/otel` |
| Web (new projects) | `github.com/labstack/echo/v5` |
| Postgres | `github.com/jackc/pgx/v5` with `pgxpool` |
| Tests | `github.com/stretchr/testify` |
| Mocks | `github.com/vektra/mockery/v3` |
| Redis tests | `github.com/alicebob/miniredis/v2` |
| Lint | `golangci-lint` v2 |

## Config

- Always load the YAML file first, then environment variables on top. The
  environment wins.
- Every field has a `koanf` tag naming its YAML key.
- An environment variable is the app's prefix plus the key in upper case, with `_`
  as the only separator, nested or not: `db_timeout` is `APP_DB_TIMEOUT` and
  `redis.url` is `APP_REDIS_URL`.
- `_` is ambiguous, so never split variable names on it. Match them against the
  keys of the config struct, as below. This also covers keys missing from the YAML.
- Don't define two keys with the same variable name, such as `db_timeout` and
  `db.timeout`.
- Never set defaults, in code or by merging a defaults map. A missing key leaves
  the zero value.
- Never fail on missing or extra keys: no required-field validation, no
  `ErrorUnused`. Do return errors for an unreadable file, invalid YAML or a value
  of the wrong type.

```go
const envPrefix = "APP_"

type Config struct {
	Server   Server   `koanf:"server"`
	Postgres Postgres `koanf:"postgres"`
}

type Server struct {
	Address         string        `koanf:"address"`
	ShutdownTimeout time.Duration `koanf:"shutdown_timeout"`
}

type Postgres struct {
	DSN string `koanf:"dsn"`
}

func Load(path string) (Config, error) {
	k := koanf.New(".")
	if err := k.Load(file.Provider(path), yaml.Parser()); err != nil {
		return Config{}, fmt.Errorf("load config %q: %w", path, err)
	}

	keys, err := envKeys()
	if err != nil {
		return Config{}, err
	}
	opt := env.Opt{
		Prefix: envPrefix,
		// Unknown variables map to an empty key, which koanf ignores.
		TransformFunc: func(name, value string) (string, any) { return keys[name], value },
	}
	if err := k.Load(env.Provider(".", opt), nil); err != nil {
		return Config{}, fmt.Errorf("load config from environment: %w", err)
	}

	var cfg Config
	if err := k.Unmarshal("", &cfg); err != nil {
		return Config{}, fmt.Errorf("unmarshal config: %w", err)
	}
	return cfg, nil
}

// envKeys maps each environment variable name to its config key, for example
// APP_SERVER_SHUTDOWN_TIMEOUT to server.shutdown_timeout.
func envKeys() (map[string]string, error) {
	k := koanf.New(".")
	if err := k.Load(structs.Provider(Config{}, "koanf"), nil); err != nil {
		return nil, fmt.Errorf("read config keys: %w", err)
	}

	keys := make(map[string]string)
	for _, key := range k.Keys() {
		keys[envPrefix+strings.ToUpper(strings.ReplaceAll(key, ".", "_"))] = key
	}
	return keys, nil
}
```

## Commands

Commands live in `internal/cmd`. Each child has its own constructor and is
registered in the root command. Actions return errors; only `main` exits.

```go
func NewRoot() *cli.Command {
	return &cli.Command{
		Name: "app",
		Flags: []cli.Flag{
			&cli.StringFlag{Name: "config", Aliases: []string{"c"}, Usage: "config file path", Required: true},
		},
		Commands: []*cli.Command{
			newServeCommand(),
		},
	}
}
```

## Lifecycle

Every long-running process shuts down gracefully.

```go
func main() {
	os.Exit(run())
}

func run() int {
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	if err := cmd.NewRoot().Run(ctx, os.Args); err != nil {
		slog.Error("command failed", "error", err)
		return 1
	}
	return 0
}
```

- Pass that context down everywhere. Cancelling it stops servers, consumers and
  workers.
- On shutdown: stop accepting work, drain what is in flight within a timeout,
  then close dependencies (pools, clients) in reverse order of creation.
- Cleanup after cancellation needs a fresh context with a timeout, not the
  cancelled one.
- Every goroutine has an owner that waits for it to finish.
- Echo v5 drains by itself when its context is cancelled:

  ```go
  sc := echo.StartConfig{Address: cfg.Server.Address, GracefulTimeout: cfg.Server.ShutdownTimeout}
  if err := sc.Start(ctx, e); err != nil {
  	return fmt.Errorf("run server: %w", err)
  }
  ```

  Handlers take `c *echo.Context`, a pointer to a struct (it was an interface in v4).

## Telemetry

`internal/telemetry` is one package that sets up all three signals:

- `logger.go` builds the `*slog.Logger` and also calls `slog.SetDefault`.
- `tracing.go` builds the OpenTelemetry tracer provider and also calls
  `otel.SetTracerProvider` and `otel.SetTextMapPropagator`.
- `metrics.go` builds the OpenTelemetry meter provider and also calls
  `otel.SetMeterProvider`.

Rules:

- Set telemetry up first and shut it down last. The tracer and meter providers
  need `Shutdown(ctx)` on exit, or buffered data is lost.
- Settings come from config. With no endpoint configured, don't create an
  exporter; the app still runs.
- Log with key-value attributes, not formatted strings. Use the `Context`
  variants (`slog.InfoContext`) when a context is available.
- Never log secrets or put them in span attributes. Don't use unbounded values
  such as user IDs as metric attributes.

## Postgres

- Use `pgxpool.Pool` in applications, not single connections, and pgx's native
  API rather than `database/sql`.
- Scan rows with `pgx.CollectRows` and `pgx.RowToStructByName`.
- Always use query parameters; never build SQL from input.
- To test code that depends on real SQL behavior, use
  `github.com/jackc/pgx/v5/pgxtest` against a real Postgres. To unit test without
  a database, use `github.com/pashagolub/pgxmock` (latest major).
- pgxmock can lag behind pgx and fail to compile against its newest release. If it
  does, don't downgrade pgx. In the package that runs the queries, declare a small
  interface with only the pool methods it uses, and write the mock by hand in
  `internal/mocks`:

  ```go
  // DB is the part of *pgxpool.Pool this package uses.
  type DB interface {
  	Query(ctx context.Context, sql string, args ...any) (pgx.Rows, error)
  	QueryRow(ctx context.Context, sql string, args ...any) pgx.Row
  	Exec(ctx context.Context, sql string, args ...any) (pgconn.CommandTag, error)
  }
  ```

## Language

- Use modern syntax and standard library features: `for i := range n`, `min`,
  `max`, `slices`, `maps`, `cmp.Or`, iterators, `sync.WaitGroup.Go`,
  `errors.AsType`, `new(expr)`. `go fix ./...` applies many of them.
- Prefer concrete types, then generics, over `any`. Use `any` only when the type
  is truly unknown. Never write `interface{}`.
- Interfaces belong to the package that uses them, not the one that implements
  them. Keep them small. Constructors return concrete types.
- `ctx context.Context` is the first parameter and is never stored in a struct.
- Avoid mutable globals and `init()`; pass dependencies through constructors.

## Naming

- Abbreviations are fully upper case: `UserID`, `HTTPClient`, `APIURL`; not
  `UserId`. When unexported and leading, fully lower case: `id`, `urlPath`.
- Don't repeat the package name: `user.Service`, not `user.UserService`.
- No `Get` prefix on getters.

## Errors

- Wrap with context: `fmt.Errorf("create user: %w", err)`. Lower case, no
  trailing punctuation.
- Compare with `errors.Is` and `errors.AsType`, never by string or `==`.
- Either return an error or log it, not both.

## Tests

- Always write or update tests for new features and changes. For a bug fix, add a
  test that fails without the fix.
- No filler tests. Each test covers one behavior or edge case that could really
  break, and each edge case is tested exactly once. Before adding a test, check
  that no existing one covers the case; extend its table instead of repeating it.
- Test getters and setters too.
- Use testify: `require` when the test can't continue, `assert` otherwise.
- Prefer table-driven tests with `t.Run`. Use `t.Context()` and `t.Cleanup()`.
- Test Redis code with `miniredis.RunT(t)`.
- Don't synchronize with `time.Sleep`; use `testing/synctest` or channels.

### Mocks

- Generate mocks with mockery. The only hand-written mock allowed is the pgx one,
  when pgxmock doesn't compile (see Postgres). They all go in `internal/mocks`.
- List each interface by name in `.mockery.yaml`. Never use `all: true`. Run
  `make mocks` after changing one.
- All mocks, hand-written too, carry `//go:build dev`, which keeps them out of
  production builds. Run tests and lint with `-tags=dev` (the Makefile does), and
  never build a release with it.
- Create mocks with `mocks.NewMockX(t)`, which asserts expectations on cleanup,
  and set them through `.EXPECT()`.
- Put tests that use mocks in an external package (`package user_test`), because
  a mock may import the package under test.
- If two packages declare interfaces with the same name, set `structname` and
  `filename` on one of them so the mocks don't collide.

## Docker

- Dockerfiles have two stages: a `golang` Alpine image builds a static binary, and
  a plain `alpine` image runs it.
- The runtime image includes `curl`, `ca-certificates`, `bind-tools` (`nslookup`)
  and `tzdata`, and runs as a non-root user.
- Pin both images to the latest stable version, never `latest`.
- Never build with `-tags=dev`, and use the exec form of `ENTRYPOINT` so the app
  receives SIGTERM.
- Don't copy config files or secrets into the image; mount them at runtime. Add a
  `.dockerignore` covering `.git`, local config and coverage files.

## Tooling

For a new project, copy these and fill in the placeholders:

- [templates/Makefile](templates/Makefile) to `Makefile`
- [templates/golangci.yaml](templates/golangci.yaml) to `.golangci.yaml`
- [templates/mockery.yaml](templates/mockery.yaml) to `.mockery.yaml`
- [templates/Dockerfile](templates/Dockerfile) to `Dockerfile`

The Makefile has one `test` target that takes options: `make test`,
`make test COVER=1`, `make test PKG=./internal/user ARGS="-run TestFind -v"`. Don't
add separate targets for test variants.

Before finishing any change, run `make lint` and `make test`, or the project's
equivalents.
