# Spring Boot Project Pack

Optional ShipFrame guidance for Spring Boot services (Java or Kotlin). Repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `pom.xml` with `spring-boot-starter-parent`/`spring-boot-dependencies`, or `build.gradle(.kts)` with the `org.springframework.boot` plugin.
- Wrappers `mvnw`/`gradlew`; Java version from `java.version`/toolchains, `.java-version`, `.sdkmanrc`, or Docker/CI images.
- Starters in use (web vs webflux, data-jpa, security, actuator), migration tool (Flyway, Liquibase), and profiles in `application*.yml|properties`.

## Commands

- Use the wrapper the repo ships (`./mvnw`, `./gradlew`) and CI-defined goals/tasks; don't assume a global Maven/Gradle.
- Typical lifecycles: Maven `verify` (tests + integration tests), Gradle `check`/`build`; run only what the repo defines.
- Static analysis (Checkstyle, SpotBugs, PMD, Spotless, ktlint/detekt) only when configured. Testcontainers-based tests need a container runtime.

## Review focus

- Spring Security: filter chain rules, method security (`@PreAuthorize`), CSRF settings for browser clients, CORS config.
- Input validation (`@Valid`, Bean Validation) on request bodies; DTOs instead of exposing JPA entities.
- JPA: N+1 and lazy-loading outside transactions, `@Transactional` boundaries (self-invocation bypasses proxies), native queries with parameters.
- Actuator endpoints exposure and authentication; no secrets in `application*.yml` committed to the repo.
- Blocking calls in WebFlux reactive chains.
- Migrations (Flyway/Liquibase) are forward-safe; `ddl-auto` not used to mutate production schemas.

## Release/verify

- Local proof: build with tests (unit + integration), static analysis, and the artifact/image builds.
- Deployed proof: actuator health/readiness (if exposed), migration history applied, and affected endpoints in the target environment.
- Report local and deployed evidence separately.

## Docs

- https://docs.spring.io/spring-boot/index.html (versioned docs selectable) and https://docs.spring.io/spring-framework/reference/
- https://docs.spring.io/spring-security/reference/
- Use `live-docs` with the Spring Boot version from the build file/BOM.
