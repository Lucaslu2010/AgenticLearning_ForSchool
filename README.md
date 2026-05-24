# Anna Webversion（Non-Avatar）

Anna Webversion is the non-avatar version of Anna / Hermes, designed for school and learning environments.

This version separates the student-facing GUI from the actual agent runtime. The student client is a native macOS Swift app, while the server runs Hermes, manages users, stores files, handles RAG, and keeps memory isolated per user.

## Project Structure

```text
SwiftAnna/
  Native macOS SwiftUI client

Webversion/
  Python bridge, Web Mode logic, client/server helpers

Webversion/server/
  Web Agent Server for users, files, RAG, memory, and admin management

assets/
  App icons and shared visual assets

venv/
  Python virtual environment

scripts/build_app.sh
  Builds the non-avatar macOS app
```

## Main Features

- Native macOS SwiftUI client
- Login required before entering the app
- Multi-user server support
- Student and teacher account roles
- Client registration creates student accounts only
- Teacher accounts can only be created from the server management page
- Separate files, RAG, memory, and chat data for every user
- Multiple independent chats per user
- Shared files, RAG, and memory across chats
- File upload, delete, refresh, and reindex
- Original RAG source browser with detail view
- Web Mode connection to a remote Hermes server
- Server-side Hermes gateway
- Optional location sharing
- macOS `.app` packaging support

---

# Student Client Usage

## Run From Source

From the project root:

```bash
cd SwiftAnna
swift run AnnaSwift
```

When the app starts, it automatically launches the local Python bridge:

```text
Webversion/swift_bridge.py
```

The user must log in before entering the main app.

## Connect To A Server

Open Settings in the client and enter the server address.

Example remote server:

```text
http://your-server-ip:8765
```

Example local server:

```text
http://127.0.0.1:8765
```

After setting the server address, the user can log in or register.

## Register An Account

Students can register from the client.

New registrations are not active immediately. They enter a pending state and must be approved by the server administrator.

Client-side registration always creates:

```text
student
```

Students cannot create teacher accounts from the client.

## Chat Management

The left chat management sidebar allows the user to create multiple independent chats.

Each chat has its own conversation context, while sharing the same user-level:

- Files
- RAG
- Memory
- Account settings

Chat names update automatically after the first conversation begins.

## File Management

Students can upload files from the `+` button next to the chat bar or from the Files view.

The Files view supports:

- Uploading files
- Viewing uploaded files
- Deleting files
- Refreshing the file list
- Reindexing files
- Browsing Original RAG sources
- Viewing RAG source details

Uploaded files are sent to the server and stored inside that user's private server-side folder.

## Build The Student App

From the project root:

```bash
./scripts/build_app.sh
```

The built app is created at:

```text
dist/AnnaSwift.app
```

The app bundle includes:

- Swift client
- `Webversion` Python files
- Root `venv`
- App icon
- Local ad-hoc signing

If macOS signing fails because of extended attributes, run:

```bash
xattr -cr dist/AnnaSwift.app
codesign --force --deep --sign - dist/AnnaSwift.app
```

Note: the current virtual environment may still depend on a local Python 3.8 installation, depending on how the venv was created.

---

# Server Usage

## Start The Web Agent Server

From the project root:

```bash
python3 Webversion/server/web_agent_server.py
```

By default, the server listens on:

```text
http://0.0.0.0:8765
```

Health check:

```bash
curl http://127.0.0.1:8765/v1/health
```

For a remote server, replace `127.0.0.1` with the server IP.

## Hermes Gateway

The server needs Hermes to be installed and discoverable.

The server can start the Hermes gateway through this endpoint:

```bash
curl -X POST http://127.0.0.1:8765/v1/gateway/start
```

Check health:

```bash
curl http://127.0.0.1:8765/v1/health
```

When the response contains:

```json
"gateway_ready": true
```

Hermes gateway is ready.

## Management Page

The server includes a web management page:

```text
http://server-ip:8765/management
```

The management page can be used to:

- View users
- Approve or reject pending student registrations
- Create teacher accounts
- Manage account status

Teacher accounts can only be created from the management page.

## User Isolation

Each user has a private server-side data folder:

```text
Webversion/server/data/users/<username>/
```

Each user can only access their own:

- Files
- RAG
- Memory
- Chat data
- Upload records

The server is designed to block cross-user folder access.

## RAG And File Storage

Uploaded files are stored server-side and indexed into the user's private RAG database.

If a file is missing from the server but still needed, the server can ask the client to re-upload it.

RAG configuration is stored on the server side:

```text
Webversion/server/config.json
```

Example configuration:

```json
{
  "embedding_provider": "siliconflow",
  "embedding_api_style": "openai",
  "embedding_api_key": "your-api-key",
  "embedding_base_url": "https://api.siliconflow.cn/v1",
  "embedding_model": "BAAI/bge-m3",
  "embedding_dimensions": ""
}
```

Restart the server after changing RAG configuration.

## Server Data Directory

Runtime server data is stored in:

```text
Webversion/server/data/
```

This may include:

- User folders
- Uploaded file records
- RAG databases
- Hermes gateway logs
- Memory backups

Do not publish real `server/data` contents to GitHub.

---

# Build And Release

Build the non-avatar Webversion app:

```bash
./scripts/build_app.sh
```

Output:

```text
dist/AnnaSwift.app
```

The `.app` is intended for the student client.

The server should usually be deployed separately with:

```bash
python3 Webversion/server/web_agent_server.py
```

Make sure the server has:

- Hermes installed
- Python dependencies installed
- RAG embedding API key configured
- Network access on port `8765`
- Secure user and data storage

---

# Important Notes

- The student app is mainly a GUI.
- Hermes, RAG, memory, and user files are handled server-side in Web Mode.
- Students cannot create teacher accounts.
- API keys should be configured on the server, not inside student clients.
- Do not include real server runtime data in published builds.
- If app signing fails, clear extended attributes and sign again.
