<div align="center">

![Platform](https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-0078D6?logo=windows&logoColor=white)
![License](https://img.shields.io/badge/license-Apache%202.0-blue.svg)

English | [فارسی](README.FA.md)

</div>

# System Hide — Windows File & Folder Attribute Manager

A fast, lightweight, and zero-dependency interactive Windows Batch utility (`System-Hide.bat`) designed to hide and restore files and directories natively using Windows **System + Hidden** (`+s +h` / `-s -h`) attributes.

Unlike third-party "folder locker" programs that move files into proprietary hidden vaults, alter extensions, or risk data loss through broken encryption wrappers, **System Hide** modifies **only native file-system attributes** via `attrib`. Your files are **never** deleted, encrypted, renamed, compressed, or moved.

---

## ✨ Features

- **⚡ 100% Native & Zero Dependencies:** Pure Windows Batch (`.bat`) powered exclusively by `cmd.exe` and `attrib`. No PowerShell, Python, .NET, or external runtimes required.
- **🔒 Non-Destructive by Design:** Applies `attrib +s +h` to hide and `attrib -s -h` to restore. Data stays untouched in its original path at all times.
- **🛡️ Smart Self-Protection:** Automatically detects and skips `System-Hide.bat` in **Hide** mode (even when hiding a parent folder recursively or using *Select All*). In **Unhide** mode, the script is intentionally **not** skipped so it can restore itself if hidden externally.
- **🔢 Advanced Multi-Select & Range Engine:** Toggle items effortlessly in interactive list mode using single numbers, space-separated lists, commas, semicolons, ranges, or mixed expressions (`2`, `1 3 5`, `1,3,5`, `1;3;5`, `1-3`, `1 3-5`) in a single input.
- **⭐ Live Attribute & Type Indicators:** Every list displays real-time status badges showing selection state (`[X]` / `[ ]`), visibility (`[H] *` for Hidden vs. `[V]` for Visible), and item type (`[D]` with trailing `\` for directories vs. `[F]` for files).
- **🖱️ Full Drag & Drop Support:** Drag one or multiple files and folders (including paths containing spaces, parentheses, or `&`) into the terminal prompt—or drop them **directly onto the `System-Hide.bat` icon** in File Explorer to launch straight into **Drop Mode**.
- **🧭 Consistent, Crash-Proof Navigation:** Universal `Y` confirmation across every screen, `B` to step back anywhere, `N` to return to the selection list without losing selections, and `0` to exit cleanly. Invalid inputs never crash or abruptly close the console.
- **🎨 High-Contrast Black & Green TUI:** Clean `78×32` console interface (`color 0A`) built with pure ASCII borders, `UTF-8 with BOM` encoding, and `CRLF` line endings for rock-solid compatibility across Windows consoles.

---

## 🧭 Operation Modes

Both **Hide (`[1]`)** and **Unhide (`[2]`)** share a clean, unified three-mode workflow—plus direct Explorer **Drop Mode**:

| Mode | Description |
| :--- | :--- |
| **`[1]` Everything in Folder** | Scans the current folder (`%~dp0`), previews all items with `[H] *` / `[V]` status, and hides or unhides everything recursively upon pressing `Y` (skipping `System-Hide.bat` in Hide mode). |
| **`[2]` Select from List** | Interactive checklist of all visible and hidden items (`dir /a /b`). Toggle individual items, lists, or ranges (`1 3-5`, `1,3,5`), use `[A]` Select All or `[C]` Clear, preview selected items, and confirm with `Y`. |
| **`[3]` Drag & Drop / Type Path** | Drag one or many files/folders from File Explorer into the terminal window (or type a full path like `"C:\MyFolder\File.txt"`), review the preview list, and process with `Y`. |
| **Icon Drop Mode** | Drag and drop files/folders directly onto `System-Hide.bat` in File Explorer to open **Drop Mode** immediately, choose `[1] Hide them` or `[2] Unhide them`, preview, and confirm with `Y`. |

---

## 🚀 How to Use

### Standard Interactive Usage

1. Place **`System-Hide.bat`** inside the folder you want to manage (or anywhere if you plan to use Drag & Drop).
2. **Double-click** `System-Hide.bat` to open the Main Menu.
3. Press **`1`** for **Hide** (`attrib +s +h`) or **`2`** for **Unhide** (`attrib -s -h`).
4. Choose your preferred method:
   - Press **`1`** to process everything in the current folder.
   - Press **`2`** to open the interactive selection list, type numbers/ranges such as **`1 3-5`** or **`1,3,5`** to toggle `[X]`, and press **`Y`** to proceed.
   - Press **`3`** to drag & drop files/folders from anywhere on your PC into the prompt.
5. Review the confirmation preview and press **`Y`** again to apply the changes.
6. Press **`B`** at any time to go back one step, or **`0`** to exit.

### Direct Drag & Drop onto Script Icon

1. Select one or multiple files/folders in Windows File Explorer.
2. Drag and drop them directly onto **`System-Hide.bat`**.
3. In **Drop Mode**, press **`1`** to Hide or **`2`** to Unhide, then press **`Y`** to confirm.

---

## 🖥️ Console Preview

```text
 ==========================================================================
  SYSTEM HIDE - SELECT FROM LIST - HIDE
 ==========================================================================

  Folder: C:\Users\YourName\Documents\Private
 --------------------------------------------------------------------------
  [X]=Selected [ ]=Not selected [H]=Hidden * [V]=Visible [D]=Folder [F]=File
 --------------------------------------------------------------------------

   [X] [1] [H] [D] * Photos\
   [ ] [2] [V] [F]   Photo.jpg
   [X] [3] [V] [F]   Notes.txt
   [X] [4] [V] [D]   Projects\

  Selected: 3 / 4
 --------------------------------------------------------------------------
  Type numbers to toggle: 1 3 5  or  1,3,5  or  1-3  or  1 3-5
  [A] Select All   [C] Clear   [Y] Process   [B] Back   [0] Exit
 ==========================================================================

  Toggle / Command >
```

### Status & Type Badges

| Badge | Meaning |
| :--- | :--- |
| `[X]` / `[ ]` | Item is currently **Selected** / **Not selected** in list mode. |
| `[H] *` | Item currently has the **Hidden** attribute set (marked with `*`). |
| `[V]` | Item is currently **Visible** (normal attributes). |
| `[D]` + `\` | Item is a **Directory (Folder)**; recursive `/s /d` flags are applied automatically. |
| `[F]` | Item is a **File**. |
| `[OK] *` | Attributes were updated successfully. |
| `[SKIP]` | Item was intentionally skipped (e.g., `System-Hide.bat` in Hide mode or drive roots). |
| `[ERR]` | Path was not found or invalid input was entered. |

### Universal Navigation Keys

| Key | Action |
| :--- | :--- |
| **`Y`** | Confirm / Process on every preview, list, and confirmation screen. |
| **`N`** | Cancel confirmation (returns to list while keeping `[X]` selections, or re-drags in Option 3). |
| **`B`** | Go **Back** one step from any screen (exits when pressed on the Main Menu). |
| **`0`** | Immediately **Exit** the utility from any screen. |
| **`A` / `C`** | **Select All** / **Clear** all selections in Option 2 list mode. |

---

## ⚠️ Notes & Limitations

- **Attribute-Based Visibility (Not Encryption):** `System-Hide.bat` sets the native Windows **System (`S`)** and **Hidden (`H`)** attributes ("Super Hidden"). Items remain completely invisible in File Explorer even when *"Show hidden files"* is checked, **unless** *"Hide protected operating system files (Recommended)"* is also unchecked in Explorer Folder Options. It does **not** encrypt file contents or password-protect data against forensic or command-line (`dir /a`) inspection.
- **Recursive Folder Handling:** When hiding or unhiding a directory (`[D]`), both the folder itself and all nested files and subdirectories inside it (`/s /d`) are updated together.
- **Permissions:** Standard user permissions are sufficient for personal folders and external USB/NTFS/exFAT/FAT32 drives. Administrator privileges are only needed if modifying protected OS directories (such as `C:\Program Files`).
- **Drive Roots Protected:** Passing a bare drive root (such as `C:\` or `D:\`) via Drag & Drop is automatically blocked (`[SKIP]`) to prevent accidental drive-root attribute issues.

---

## 💻 System Requirements

- **Operating System:** Windows 7, Windows 8.1, Windows 10, or Windows 11 (32-bit & 64-bit).
- **Dependencies:** None (`cmd.exe` and `attrib.exe` built into Windows).
- **Permissions:** Standard user privileges.

---

## ⚖️ Absolute Legal Disclaimer, Waiver & Limitation of Liability

This project is licensed under the **Apache License, Version 2.0**. This disclaimer expressly supplements, expands, and reinforces **Section 7 (Disclaimer of Warranty)** and **Section 8 (Limitation of Liability)** of the Apache License 2.0, and shall control to the maximum extent permitted by applicable law.

**FOR EDUCATIONAL, RESEARCH, AND INFORMATIONAL PURPOSES ONLY. NO COMMERCIAL WARRANTY OR LIABILITY IS ASSUMED.**

### 1. Complete Disclaimer of All Warranties
To the maximum extent permitted by applicable law, the Software (including all code, documentation, data, and related materials) is provided strictly on an **"AS IS"** and **"AS AVAILABLE"** basis, without any warranties or conditions of any kind, whether express, implied, statutory, customary, or otherwise. This includes, without limitation, any warranties of merchantability, fitness for a particular purpose, non-infringement, title, security, accuracy, completeness, uninterrupted or error-free operation, or freedom from viruses or other harmful components. The author(s), copyright holder(s), maintainer(s), and contributor(s) expressly disclaim all such warranties.

### 2. Absolute Limitation of Liability
Under no circumstances and under no legal theory (whether in contract, tort — including negligence, gross negligence, and willful misconduct — strict liability, product liability, or otherwise) shall the author(s), maintainer(s), contributor(s), or copyright holder(s) be liable for any damages whatsoever, including but not limited to direct, indirect, incidental, special, consequential, exemplary, punitive, or any other damages (including loss of data, profits, revenue, business interruption, system failure, hardware damage, security breaches, personal injury, or any other loss), arising out of or related to the use, inability to use, modification, distribution, or reliance upon the Software, even if advised of the possibility of such damages and even if any remedy fails of its essential purpose.

### 3. Assumption of All Risk & User Responsibility
Any use, cloning, modification, deployment, distribution, or reliance upon this Software is undertaken entirely at the user’s sole risk and discretion. The user is exclusively and solely responsible for:
- Ensuring full compliance with all applicable local, national, and international laws, regulations, export controls, and third-party terms;
- Evaluating the suitability, security, and legality of the Software for any purpose;
- Any consequences arising from its use or misuse.

Nothing in this repository constitutes legal, financial, cybersecurity, medical, architectural, or any other form of professional advice.

### 4. Broad Indemnification
By accessing, downloading, cloning, forking, viewing, compiling, distributing, or using any part of this repository, you irrevocably agree to indemnify, defend, and hold harmless the author(s), contributor(s), and copyright holder(s) from and against any and all claims, demands, actions, proceedings, liabilities, damages, losses, costs, and expenses (including reasonable attorneys’ fees and legal costs) arising out of or related to your access, use, misuse, modification, distribution, or violation of this disclaimer or any applicable law.

### 5. Severability & Maximum Enforceability
If any provision of this disclaimer is held to be unenforceable or invalid under applicable law, such provision shall be modified to the minimum extent necessary to make it enforceable, or if modification is not possible, severed. The remaining provisions shall continue in full force and effect. This disclaimer shall be interpreted to provide the maximum protection permitted by law.

### 6. No Waiver of Non-Waivable Rights
Nothing in this disclaimer is intended to exclude or limit any liability that cannot be excluded or limited under applicable mandatory law (including liability for death or personal injury caused by negligence in jurisdictions where such exclusion is prohibited). In such cases, liability is limited to the maximum extent permitted by law.
