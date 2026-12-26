# ShipFrame — flujos de trabajo con IA para equipos

<p align="center"><img src="https://raw.githubusercontent.com/juanitourquiza/shipframe/main/docs/assets/brand/shipframe-lockup-universal.svg" alt="ShipFrame — flujos de trabajo con IA para equipos" width="340"></p>

[English](README.md) · [Landing](https://shipframe.hackeruna.com/es/) · [Guía rápida](https://shipframe.hackeruna.com/es/quickstart/)

**Los agentes de IA escriben código rápido. ShipFrame hace que lo entreguen como
un equipo:** planificar antes de codear, escribir primero el test que falla,
revisar el diff de forma independiente y mostrar evidencia antes de decir "listo".

ShipFrame son skills en Markdown, flujos de agentes e instaladores para
**Claude Code, Codex CLI, OpenCode y cualquier agente compatible con AGENTS.md**
(Cursor, Gemini CLI, GitHub Copilot, Windsurf, Cline, …). Funciona con **GitHub
Issues, GitLab, Jira, Linear, ClickUp o sin tracker**. Licencia MIT, sin telemetría.

<p align="center"><img src="https://raw.githubusercontent.com/juanitourquiza/shipframe/main/docs/assets/demo-codex-issue-1.gif" alt="Ejecución real: ShipFrame + Codex arreglan el issue #1 de shipframe-demo con el test primero y abren un PR borrador con evidencia" width="760"></p>
<p align="center"><sub>Ejecución real sin editar (acelerada 1,6×). Pruébalo en el <a href="https://github.com/juanitourquiza/shipframe-demo">repo demo</a>.</sub></p>

## Instalación rápida

| Agente | Comando |
|---|---|
| Claude Code | `npx shipframe install --claude` |
| Codex CLI | `npx shipframe install --codex` |
| OpenCode | `npx shipframe install --opencode` |
| Cursor, Gemini CLI, Copilot, Windsurf, Cline, … | `npx shipframe install --agents` (dentro del proyecto) |
| Hermes Agent | `hermes plugins install shipframe` |

Con Homebrew o el instalador de una línea:

```bash
brew tap juanitourquiza/shipframe && brew install shipframe && shipframe install --claude
# o
curl -fsSL https://raw.githubusercontent.com/juanitourquiza/shipframe/main/install.sh | bash
```

Después, dentro de un proyecto, deja que ShipFrame detecte su stack y sus reglas:

```bash
npx shipframe init      # crea .shipframe/profile.md; --dry-run para previsualizar
```

Requisitos: macOS, Linux o Windows (nativo con `npx` y Git for Windows, o WSL), Node.js 18+ y Git. El instalador de
una línea usa el último tag estable; `SHIPFRAME_REF=main` (o un tag) elige otra
revisión. Mantenlo al día con `shipframe upgrade` y revísalo con
`shipframe doctor`. Guía completa (en inglés): [docs/install.md](docs/install.md).

## Cómo encaja todo

<p align="center"><img src="https://raw.githubusercontent.com/juanitourquiza/shipframe/main/docs/assets/how-it-works-light.svg" alt="Cómo encaja ShipFrame: un hook clasifica cada mensaje; el orquestador carga el contexto y delega en agentes de plan, tests primero e implementación; un revisor independiente aprueba o bloquea; se recoge evidencia real y se abre un PR borrador." width="860"></p>

Un hook clasifica cada mensaje: las preguntas se responden directo y el trabajo real va al orquestador, que carga el contexto del proyecto y elige uno de 23 intents. Si el orquestador intenta editar archivos por su cuenta, un guard te pide aprobación, así los cambios pasan por los agentes: plan → tests que fallan → implementación mínima → revisión independiente → evidencia real → PR borrador.

## Pruébalo

Abre tu agente en un repositorio y pídele lo que necesitas. ¿No tienes un repo a mano? Clona
[shipframe-demo](https://github.com/juanitourquiza/shipframe-demo): tiene issues reales para practicar.

```text
Planifica el issue #42 y divídelo en subtareas.
Implementa el rate limit del login según el plan, con tests primero.
Revisa mis cambios antes de abrir el PR.
Hoy publicamos la v2.3: ¿qué evidencia nos falta?
```

Las tareas pueden venir de cualquier tracker o de una descripción pegada; ver
[docs/trackers.md](docs/trackers.md).

Si tu versión de Homebrew exige confianza para taps externos, ejecuta el comando
exacto que Homebrew imprime (por ejemplo,
`brew trust --formula juanitourquiza/shipframe/shipframe`) y vuelve a correr
`brew install shipframe`.

## Apoya el proyecto con una estrella

Si ShipFrame te ahorra tiempo, una estrella ayuda a que otros equipos lo
encuentren:

```bash
shipframe star          # si instalaste con Homebrew
./install.sh --star     # clon local; usa tu login de gh
```

El instalador también pregunta una sola vez —solo en sesiones interactivas—
después de una instalación exitosa. Puedes desactivarlo para siempre con
`--no-star-ask` o `SHIPFRAME_NO_STAR_ASK=1`. Las instalaciones no interactivas
(como `curl | bash`) solo muestran el enlace. `--uninstall --purge` elimina el
marcador "una vez por máquina" junto con el resto del estado de ShipFrame.
ShipFrame nunca agrega la estrella por ti sin un "sí" explícito.

En Hermes Agent, ShipFrame se instala como plugin nativo y sus skills quedan
disponibles con el espacio de nombres `shipframe:<skill>`. La entrada del
catálogo ya está mergeada (`plugin-catalog/shipframe.yaml`, v1.2.0), así que
instala la release revisada desde el catálogo:

```bash
hermes plugins install shipframe
```

Para instalar directamente desde este repositorio (por ejemplo, para probar un
commit no publicado):

```bash
hermes plugins install juanitourquiza/shipframe
```

Para instalar desde un clon local:

```bash
git clone https://github.com/juanitourquiza/shipframe ~/tools/shipframe
cd ~/tools/shipframe
./install.sh --codex
./install.sh --claude
./install.sh --opencode
```

## Live Docs opcional con Context MCP

La skill `live-docs` consulta documentación compatible con la versión de las dependencias antes de cambios que utilicen APIs externas. ShipFrame recomienda Context MCP para docs locales y versionadas, pero ShipFrame funciona normalmente sin Context y nunca instala herramientas ni modifica configuración MCP automáticamente.

Activa Context solo cuando quieras ese proveedor adicional de Live Docs:

```bash
npm install -g @neuledge/context
claude mcp add context -- context serve
codex mcp add context -- context serve
# OpenCode v2: agrega command ["context", "serve"] bajo mcp.servers.context en ~/.config/opencode/opencode.json
```

Valida la configuración opcional con:

```bash
./install.sh --doctor
```

Nota legacy avanzada: `./install.sh --sync-docs` sigue existiendo para manifests explícitos antiguos, pero ya no es el camino recomendado.

## Reviewer de PRs con IA (opt-in)

ShipFrame puede instalar un revisor CI optativo que detecta GitHub Actions o
GitLab CI desde `origin` y revisa cada PR/MR con tu propio proveedor de IA. Es
la contraparte automatizada de `code-review`: conserva un comentario que se
actualiza con cada push y no puede subir cambios al repositorio.

```bash
./install.sh --codex --pr-review nan-builders
# proveedores: nan-builders | claude | openai | custom | off
# personaliza el modelo sugerido si quieres:
./install.sh --codex --pr-review nan-builders --pr-review-model glm5.3
# custom requiere SF_REVIEW_BASE_URL y SF_REVIEW_MODEL
# usa --pr-review-platform github|gitlab para remotos ambiguos o autohospedados
```

Durante la instalación interactiva puedes activarlo, elegir proveedor y
personalizar el modelo sugerido; si no hay un `origin` compatible, se omite. El
instalador añade el workflow específico de GitHub o GitLab y
`scripts/sf_pr_review.py`. Configura `SF_REVIEW_API_KEY`; en GitLab añade además
`SF_REVIEW_GITLAB_TOKEN` como variable enmascarada con permisos para crear notas
de MR. Los requests de forks se omiten. Como GitLab ejecuta CI desde el branch
fuente, habilita secretos solo para contribuidores de confianza. Para
desinstalar, ejecuta `./install.sh --uninstall --codex --project-dir "$PWD"
--yes`.

En GitLab el job corre en el stage `test`. Si tu `.gitlab-ci.yml` define
`stages:` propios, asegúrate de incluir `test` o el job fallará con un error de
stage desconocido (el instalador se detiene y te pide agregarlo si tu lista
`stages:` no lo incluye); los repos con los stages por defecto no necesitan cambios. Si
instalaste la revisión de GitLab antes de v1.1.1, vuelve a ejecutar el
instalador para refrescar `.gitlab/ci/shipframe-review.yml` (es idempotente): la
plantilla anterior usaba el stage `.post`, que GitLab podía rechazar al crear el
pipeline, y la imagen del job no incluía git.

## Flujo recomendado

1. Agrega un perfil de proyecto cuando el repo tenga reglas propias.
2. Ejecuta `project-memory-refresh` antes de trabajo no trivial.
3. Usa `feature-discovery` cuando el alcance no esté claro.
4. Usa `plan-expert` para desglosar tickets o tareas.
5. Usa `implement-task` solo cuando el alcance esté definido.
6. Ejecuta `code-review` antes de commit y PR/MR.
7. Para releases, ejecuta `project-release` y exige `deploy-evidence` antes de declarar que el deploy está completo.
8. Para cambios de alto riesgo, releases o trabajo de cliente, usa opcionalmente `proof-runner` sobre checklists con comandos `Verify:` antes de decir que pasos individuales están listos.

## Mantenimiento de documentación

ShipFrame trata la documentación como parte del cambio publicado. Cuando un
cambio afecta el instalador, comandos visibles, routing del workflow,
comportamiento público de skills, proceso de release o convenciones del
proyecto, actualiza el README y la documentación relacionada del repo en el
mismo commit/release.

## Diagnóstico, reparación y desinstalación

```bash
./install.sh --doctor --repo-only
./install.sh --doctor --all
./install.sh --repair --codex --yes
./install.sh --uninstall --all --yes
```

`--doctor` es solo lectura. `--repair` y `--uninstall` son dry-run por defecto y
solo aplican cambios con `--yes`. En OpenCode los agentes convertidos heredan el
modelo global del usuario salvo que pases `--opencode-model provider/model`.
ShipFrame no modifica `~/.codex/config.toml` ni el modelo global de Codex.

ShipFrame se instala globalmente para el usuario actual, no dentro del proyecto
desde donde corres el comando:

- Claude Code: instala el plugin `shipframe`; los hooks se gestionan desde
  `hooks/hooks.json` del plugin.
- Codex CLI: enlaza skills en `~/.agents/skills` como layout actual de Agent
  Skills, conserva symlinks compatibles en `~/.codex/skills` e inyecta el
  bloque administrado en `~/.codex/AGENTS.md`.
- OpenCode: enlaza skills en `~/.config/opencode/skills` y escribe agentes
  convertidos en `~/.config/opencode/agents`; también puede descubrir skills
  compatibles desde `~/.agents/skills` y `~/.claude/skills`. Los servidores y
  herramientas MCP de terceros se configuran en OpenCode; el conversor no los
  instala ni traduce integraciones específicas de Claude.

Ejecuta `shipframe install ...` una vez por usuario/máquina. Las reglas por
proyecto van dentro de cada repo usando `shipframe.profile.md`,
`.shipframe/profile.md` o `.shipframe/project-profile.md`.

## Usar ShipFrame desde el skills picker

ShipFrame usa el modelo nativo de discovery de cada herramienta: marketplaces
de plugins en Claude Code, Agent Skills en Codex vía `/skills`, y discovery
nativo de skills en OpenCode. Instálalo localmente, úsalo directo y mantén
modelos/configuración bajo control del usuario.

- Claude Code: agrega el marketplace con `/plugin marketplace add juanitourquiza/shipframe`, instala con `/plugin install shipframe`, recarga con `/reload-plugins` y usa `/shipframe:code-review`.
- Codex CLI: instala con `shipframe install --codex`, abre Codex, ejecuta `/skills` y llama skills con `$code-review`, `$plan-expert`, etc.
- ChatGPT/Codex plugin: abre el plugin público en https://chatgpt.com/plugins/plugins_6a88e6256bb48191a343d39dace5e05c o genera el bundle local curado de 32 skills con `python3 scripts/build-openai-plugin.py`; el plugin público de ChatGPT es una superficie independiente y conserva la publicación previa de 24 skills hasta que se envíe una actualización; el ZIP queda en `dist/openai-plugin/shipframe-openai-plugin.zip` y el packet de submission está en `docs/openai-plugin-submission.md`.
- OpenCode: instala con `shipframe install --opencode`; OpenCode carga las skills con su herramienta nativa `skill` desde `~/.config/opencode/skills` y también puede ver `~/.agents/skills`/`~/.claude/skills`.


#### Plugin local para Herdr

ShipFrame también incluye un plugin Herdr opcional en `herdr-plugin/`. Herdr
sigue siendo la superficie para workspaces/panes y ShipFrame aporta el proceso
de entrega. La acción **Start ShipFrame workflow** detecta el repo activo, corre
el doctor read-only cuando el repo activo es este checkout de ShipFrame y abre
un pane con prompts ShipFrame para Codex, Claude Code u OpenCode. No hace
merge, deploy ni cambios de configuración global.

Instala la integración Herdr por separado:

```bash
herdr plugin install juanitourquiza/shipframe/herdr-plugin --yes
```

Para desarrollo local del plugin, enlaza el subdirectorio desde un checkout:

```bash
herdr plugin link ./herdr-plugin
herdr plugin action list --plugin shipframe.workflow
herdr plugin action invoke shipframe.workflow.start-workflow
```

Homebrew no instala el plugin Herdr. `brew install shipframe` instala el toolkit
base de ShipFrame y el wrapper `shipframe`; usa el comando `herdr plugin install` para la
superficie Herdr.

## Memoria de proyecto opcional respaldada por Git

ShipFrame puede inicializar una memoria Markdown pequeña en `.shipframe/memory/`
cuando el usuario lo elige mediante `project-memory-init`. El instalador solo
muestra la sugerencia: no crea archivos, no guarda consentimiento ni publica en
GitHub. El consentimiento queda en el `.git/config` local del repo (compartido
por sus worktrees vinculados). Mantener la memoria local no autoriza publicarla. GitHub requiere revisión y confirmación
separadas y crea únicamente un Draft PR documental; nunca hace merge ni push a la
rama principal. Sin `gh` o autenticación, conserva la memoria local y explica los
pasos faltantes. En repositorios públicos avisa explícitamente antes de publicar.

Engram sigue siendo recomendado, opcional e independiente para memoria entre
proyectos y sesiones. No se sincroniza con esta memoria Git. Claude Code, Codex CLI
y OpenCode conservan su flujo existente si no se activa esta opción.

## Memoria persistente opcional con Engram

ShipFrame funciona sin un sistema de memoria, pero Engram es recomendado cuando
quieres que los agentes recuerden decisiones, bugs corregidos, convenciones y
resúmenes entre sesiones de Claude Code, Codex CLI y OpenCode.

ShipFrame solo revisa si `engram` está disponible y muestra instrucciones; no lo
instala ni lo configura automáticamente.

```bash
brew install gentleman-programming/tap/engram
engram setup codex
engram setup opencode
claude plugin marketplace add Gentleman-Programming/engram && claude plugin install engram
```

Igual que ShipFrame, Engram se configura globalmente para el usuario/agente
actual. Las reglas específicas de cada proyecto siguen viviendo en el perfil de
ShipFrame dentro de cada repo.

## Compatibilidad GitHub/GitLab

ShipFrame trabaja con repos Git y puede cerrar el ciclo con Draft Pull Requests en GitHub o Draft Merge Requests en GitLab:

- GitHub usa la CLI `gh` y crea PRs con `gh pr create --draft`.
- GitLab usa la CLI `glab` y crea MRs con `glab mr create --draft`.
- El skill `create-pr` conserva su nombre por compatibilidad, pero soporta PR/MR mediante `--provider <auto|github|gitlab>`; `auto` detecta el proveedor desde `origin`.
- Si falta autenticación, ShipFrame debe detenerse y mostrar el comando exacto: `gh auth login` para GitHub o `glab auth login` para GitLab.

Para preparar GitLab localmente en macOS con Homebrew:

```bash
brew install glab
glab auth login
glab auth status
```
