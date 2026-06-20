# Separar el monorepo en 3 repos de GitHub

## Resultado esperado

```
htdocs/
├── yayegue-api/       ← Laravel (raíz = composer.json)
├── yayegue-app/       ← Flutter (raíz = pubspec.yaml)
└── yayegue-platform/  ← Docs, docker-compose, workspace
```

## Prerrequisitos

- Git 2.x
- Acceso para crear 3 repos vacíos en GitHub

Para **Opción A** (recomendada): instalar [git-filter-repo](https://github.com/newren/git-filter-repo).

Para **Opción B**: solo Git (usa `git subtree split`, ya incluido).

---

## Instalar git-filter-repo (Windows)

`git filter-repo` **no viene con Git**. Tras instalarlo, el ejecutable se llama `git-filter-repo` (con guion), no `git filter-repo`.

```powershell
pip install git-filter-repo
```

Verificar:

```powershell
git-filter-repo --version
```

Si el comando no se encuentra (PATH), usa la ruta completa o el módulo Python:

```powershell
# Opción 1: ruta típica tras pip install --user
& "$env:APPDATA\Python\Python313\Scripts\git-filter-repo.exe" --version

# Opción 2: sin depender del PATH
python -m git_filter_repo --version
```

En los pasos siguientes, sustituye `git-filter-repo` por `python -m git_filter_repo` si hace falta.

> **Nota:** Si aparece `git: 'filter-repo' is not a git command`, estás usando el subcomando incorrecto. Usa `git-filter-repo` (con guion) o `python -m git_filter_repo`.

---

## Paso 1 — Crear repos vacíos en GitHub

- `yayegue-api`
- `yayegue-app`
- `yayegue-platform`

No inicialices con README si vas a push con historial filtrado.

### Importante: commitear `platform/` antes del split

`git-filter-repo` solo extrae archivos que **ya están en el historial Git**. Si una carpeta es untracked (`git status` muestra `?? platform/`), el filtro deja un repo **sin commits** y el push falla con:

```
error: src refspec main does not match any
```

Antes de filtrar platform, en el monorepo:

```powershell
cd d:\xampp\htdocs\yayegue
git add platform/
git commit -m "Add yayegue-platform: docs, docker-compose, workspace"
```

Si `platform/` nunca tuvo historial, puedes crear el repo directamente (sin filter-repo):

```powershell
cd d:\xampp\htdocs\yayegue\platform
git init
git add .
git commit -m "Initial commit: yayegue-platform"
git branch -M main
git remote add origin https://github.com/TU_ORG/yayegue-platform.git
git push -u origin main
```

---

## Opción A — Con git-filter-repo (historial limpio)

### Extraer yayegue-api

```powershell
git clone d:\xampp\htdocs\yayegue d:\xampp\htdocs\yayegue-api-split
cd d:\xampp\htdocs\yayegue-api-split
git-filter-repo --path api/ --path-rename api/:
git remote add origin https://github.com/TU_ORG/yayegue-api.git
git branch -M main
git push -u origin main
```

### Extraer yayegue-app

```powershell
git clone d:\xampp\htdocs\yayegue d:\xampp\htdocs\yayegue-app-split
cd d:\xampp\htdocs\yayegue-app-split
git-filter-repo --path app/ --path-rename app/:
git remote add origin https://github.com/TU_ORG/yayegue-app.git
git branch -M main
git push -u origin main
```

### Extraer yayegue-platform

```powershell
git clone d:\xampp\htdocs\yayegue d:\xampp\htdocs\yayegue-platform-split
cd d:\xampp\htdocs\yayegue-platform-split
git-filter-repo --path platform/ --path-rename platform/:
git remote add origin https://github.com/TU_ORG/yayegue-platform.git
git branch -M main
git push -u origin main
```

---

## Opción B — Solo con Git (`subtree split`, sin instalar nada)

No renombra carpetas con tanta flexibilidad, pero deja el contenido de cada carpeta en la raíz del nuevo repo.

### Extraer yayegue-api

```powershell
git clone d:\xampp\htdocs\yayegue d:\xampp\htdocs\yayegue-api-split
cd d:\xampp\htdocs\yayegue-api-split
git subtree split --prefix=api -b split-api

cd d:\xampp\htdocs
git init yayegue-api
cd yayegue-api
git pull ..\yayegue-api-split split-api
git remote add origin https://github.com/TU_ORG/yayegue-api.git
git branch -M main
git push -u origin main
```

### Extraer yayegue-app

```powershell
git clone d:\xampp\htdocs\yayegue d:\xampp\htdocs\yayegue-app-split
cd d:\xampp\htdocs\yayegue-app-split
git subtree split --prefix=app -b split-app

cd d:\xampp\htdocs
git init yayegue-app
cd yayegue-app
git pull ..\yayegue-app-split split-app
git remote add origin https://github.com/TU_ORG/yayegue-app.git
git branch -M main
git push -u origin main
```

### Extraer yayegue-platform

```powershell
git clone d:\xampp\htdocs\yayegue d:\xampp\htdocs\yayegue-platform-split
cd d:\xampp\htdocs\yayegue-platform-split
git subtree split --prefix=platform -b split-platform

cd d:\xampp\htdocs
git init yayegue-platform
cd yayegue-platform
git pull ..\yayegue-platform-split split-platform
git remote add origin https://github.com/TU_ORG/yayegue-platform.git
git branch -M main
git push -u origin main
```

---

## Paso 5 — Actualizar workspace tras el split

En `yayegue-platform/yayegue.code-workspace`:

```json
{
  "folders": [
    { "path": "../yayegue-api", "name": "API (Laravel)" },
    { "path": "../yayegue-app", "name": "App (Flutter)" },
    { "path": ".", "name": "Platform" }
  ]
}
```

## Paso 6 — Ajustar docker-compose

En `yayegue-platform/docker-compose.yml`:

```yaml
env_file:
  - ../yayegue-api/.env
```

## Paso 7 — Clonar los 3 repos (nuevo dev)

Usa `clone-all.ps1` en este directorio (ajusta las URLs de GitHub).

## Limpieza

Elimina las carpetas temporales `*-split` cuando hayas verificado los push:

```powershell
Remove-Item -Recurse -Force d:\xampp\htdocs\yayegue-api-split
Remove-Item -Recurse -Force d:\xampp\htdocs\yayegue-app-split
Remove-Item -Recurse -Force d:\xampp\htdocs\yayegue-platform-split
```

## Monorepo original

Archiva o elimina el repo monorepo una vez verificado que los tres repos funcionan.
