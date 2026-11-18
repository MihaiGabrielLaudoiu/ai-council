# ai-council

[English](README.md) | Español

![Bash](https://img.shields.io/badge/Bash-5.x-4EAA25)
![Estado](https://img.shields.io/badge/estado-herramienta%20personal-lightgrey)
![Licencia](https://img.shields.io/badge/licencia-AGPL--3.0-blue)

**ai-council** lanza la misma pregunta a varios modelos y bots a la vez y guarda cada respuesta en paralelo, para poder compararlas. Es un único script de Bash, sin frameworks.

## Por qué

Ningún modelo es el mejor para todo, y leer cinco respuestas a la misma pregunta es la forma más rápida de ver en qué coinciden, en qué discrepan y cuál se está inventando datos. ai-council convierte eso en un solo comando y guarda cada ejecución en disco (`out/<fecha-hora>/<motor>.md`) para poder revisar las comparaciones después.

## Arquitectura

```mermaid
flowchart LR
    U[ask.sh 'pregunta'] --> P{selección de motores}
    P -->|local| L1[CLI de copilot]
    P -->|local| L2[CLI de amp]
    P -->|local| L3[CLI de opencode]
    P -->|local| L4[API HTTP de Ollama]
    P -->|remoto| R[ssh + AI_HELPER en tu server]
    R --> R1[APIs en la nube]
    R --> R2[bots autoalojados]
    L1 & L2 & L3 & L4 --> O[out/fecha-hora/motor.md]
    R1 & R2 --> O
    O --> S[resumen en terminal]
```

- Cada motor corre en segundo plano (`&`) con un tope de 600 s, así que el más lento marca el tiempo total y no la suma.
- Los motores remotos reciben la pregunta codificada en base64 por SSH, para que comillas y saltos de línea no rompan el shell.
- Una herramienta o modelo local que no está instalado se refleja como una línea `SKIP:` en su fichero, no como fallo de toda la ejecución.

## Uso

```sh
./ask.sh -l                                          # listar motores
./ask.sh "¿Cuál es el mejor enfoque para X?"         # todos los motores
./ask.sh -e motor-a,motor-b "pregunta"               # solo esos
```

Los motores remotos necesitan dos variables de entorno (no hay valores por defecto con secretos y nada se guarda en el repo):

```sh
export AI_SERVER=usuario@tu-server      # destino SSH
export AI_HELPER=ai_panel_ask.sh        # script despachador en ese server
```

El despachador del server recibe `<motor> <prompt-en-base64>` y devuelve la respuesta por stdout. Escribir ese auxiliar es cosa tuya: ahí viven tus claves de API.

## Salida de ejemplo

Salida real de `./ask.sh -l` en este repo:

```text
LOCAL (solo si estan aqui)
copilot
amp
opencode
ollama-qwen
REMOTO (server)
deepseek-flash
deepseek-pro
gemini-flash
groq-oss120b
openrouter-nemotron
openrouter-ling
hermes-sysadmin
hermes-secretary
hermes-finance
openhands
```

## Motores

| Motor | Dónde | Modelo / rol |
|---|---|---|
| `copilot` | CLI local | GitHub Copilot CLI |
| `amp` | CLI local | Amp |
| `opencode` | CLI local | un modelo gratuito servido por opencode |
| `ollama-qwen` | Ollama local | Qwen2.5-32B-Instruct (abliterated, GGUF Q4_K_M) |
| `deepseek-flash`, `deepseek-pro` | remoto | modelos de la API de DeepSeek |
| `gemini-flash` | remoto | Gemini Flash |
| `groq-oss120b` | remoto | gpt-oss-120b en Groq |
| `openrouter-nemotron`, `openrouter-ling` | remoto | modelos gratuitos de OpenRouter |
| `hermes-*` | remoto | bots con persona en el server (sysadmin, secretaría, finanzas) |
| `openhands` | remoto | agente OpenHands (requiere su contenedor en marcha) |

Los motores cuya herramienta no está instalada se marcan como `SKIP` y no bloquean a los demás.

## Decisiones de configuración

- **Sin secretos en el repo.** Las claves de API se quedan en el server, detrás del despachador remoto.
- **Un fichero por motor y ejecución**: la respuesta cruda queda intacta; el resumen de terminal solo quita códigos ANSI.
- **Bash puro.** Sin gestor de paquetes ni runtime: funciona en cualquier máquina con `ssh`, `curl`, `base64` y `timeout`.
- **Tiempo acotado.** Cada motor tiene un tope de 600 s para que un modelo atascado no retenga toda la ejecución.

## Qué no se incluye

- Briefs de investigación, documentos de planificación, inventarios y notas de cuotas de mi espacio de trabajo.
- La carpeta de salida (`out/`): contiene respuestas a preguntas reales.
- El despachador del server y sus claves de API.

## Licencia

[AGPL-3.0](LICENSE).
