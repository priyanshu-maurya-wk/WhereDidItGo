# WhereDidItGo for Windows

Find moves and renames on one drive or trace possible transfers between drives. Preview and reverse verified same-drive changes. This is a free, portable Windows x64 preview. It works with an existing NTFS change journal and does not need to be open when an item moves.

## Using the app

1. Extract the Windows ZIP to a folder you control. Open **WhereDidItGo.exe** normally. The .NET runtime is included. The executable is unsigned.
2. Pick a local fixed NTFS drive and a time range. Start with **Scan for moves**. This reads metadata with your existing permissions.
3. Use **Ctrl+F** to search for part of a name or folder. Narrow the list to moves, renames, files or folders. **Show in File Explorer** selects the item.
4. If Windows hid the original names, **Full scan** requests administrator permission for a separate, read-only helper. It must run as the same Windows account. Declining leaves regular scanning available. The main app disables moves when launched as administrator.
5. Choose **Review move back** or **Review rename**. Read every proposed path before confirming. If Windows hid the earlier filename, a move uses the current name and a same-folder rename cannot be reversed. Moving a folder moves its contents.
6. **Include similar moves** offers up to 200 visible, eligible items with the same two parent folders within five seconds of the selection. This is a time-based guess. Narrow the search or uncheck it to move one item. Each move can succeed or fail independently. Check the results and scan again.

Switch between **Light** and **Dark** using the top-right button. The initial theme follows Windows. Your selection is stored in `%LOCALAPPDATA%\WhereDidItGo\theme.txt`.

Test with a disposable file first. Keep backups of important data. This utility moves the current item, including any edits made since the original move. It cannot reconstruct older contents.

## Finding a transfer between drives

Windows can [copy a file and delete the source](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-movefileexw) when moving between volumes. The new item has its own file identity. WhereDidItGo compares destination creation and source deletion records, including a temporary source rename on deletion. It matches only the same item type on different drives.

- Regular scans usually have no old names. They suggest a possible source folder when the records are within 12 milliseconds. Unrelated activity can coincide.
- With names available, the app looks for the same filename within two minutes. These are still estimates. Matches with competing sources or destinations are suppressed.
- A **Possible move** is read-only. Check the destination in Explorer before deciding what to do. If you do not see a transfer, wait a few seconds and scan again, try Full scan, or search **New arrivals**. Transfers with changed names, missing source folders, heavy activity, bulk transfers or a missing journal can be missed.

## Scope and privacy

- Target Windows 10/11 x64 with an active NTFS journal. Regular reads depend on Windows support for unprivileged journal access. The app never enables or modifies journal settings.
- The time range is a filter. Windows removes old records, sometimes quickly. The app reads paired version 2 rename records up to the journal position at scan start. Per drive it retains at most 20,000 recent rename pairs and 20,000 creation/deletion signals. It shows up to 3,000 same-drive results per drive plus resolved transfer candidates.
- Folder names are resolved **as they are now** using NTFS file IDs. The previous path can change if an ancestor was renamed. Results omit items that cannot be matched to their current location, most intermediate moves, system locations, AppData, recycle-bin paths, paths of 260 or more characters and unsupported names. Some results reflect automatic activity by applications.
- Return actions are limited to same-volume moves and renames. Copies, deleted files, cross-volume transfers, network shares and missing parent folders are outside the scope of automatic recovery. Cloud sync, links, inaccessible files and busy folders can prevent moves. Case-only changes are view-only.
- Preview and confirmation check file and parent identities, volume, path and object type. The app rejects reparse points along the path, protected attributes, hard-linked files and occupied targets. The final rename uses the opened source handle with replacement disabled. No copying, merging or deletion is used for recovery.
- No account, analytics, network requests, background watcher or persistent history database. A full scan uses a local, single-user named pipe with peer process checks. Results are held in memory. Escape cancels a scan in the main window. A helper already reading may finish separately and exit. The bundled runtime can extract native components to the Windows temporary directory.

## Source and verification

Use the .NET 10 SDK on Windows x64. The project has no external application libraries. The initial build may download Microsoft runtime packs. Run PowerShell from the project folder.

```powershell
./build.ps1
```

This builds the project, runs the test executable, renders the WPF layouts with fictional sample data and packages the Windows and source ZIPs in `out`. Run without elevation from a normal folder on a supported NTFS drive. The live checks create isolated folders named WDIG followed by a GUID in the working directory. They read the journal and only move their own test files. Use `./build.ps1 -SkipLiveChecks` where a live NTFS test is unavailable. To regenerate the included icon from the vector mark, run `pwsh -STA -File ./MakeIcon.ps1`.

- `App/Core/Journal.cs` and `Native.cs` handle the Windows journal and native file calls.
- `DriveScan.cs` merges drive results and identifies possible transfers. `Paths.cs` resolves current file identities and filters results. `Restore.cs` validates and performs moves.
- `FullScan.cs` runs the optional helper. The WPF main and review windows handle search, selection and confirmation.
- `Tests/Program.cs` covers parsing, real NTFS changes, safe return, conflicts and sample layouts. `Tests/Workflow.cs` exercises a regular scan and two-file batch through the WPF controls.

The optional `dotnet run --project Tests -c Release -- --cross` integration test writes a unique disposable file, moves it to a test folder at the root of a second local fixed NTFS drive, checks the result, moves it back and cleans up. Run only with two writable test locations and active journals. Background disk activity can make the timestamp evidence ambiguous.

Manual validation still needed before wider distribution includes accepting and declining the multi-drive full-scan UAC prompt, verifying original names for an actual rename, Explorer selection, other supported Windows versions and mixed-DPI displays. The automated rename-back test supplies known filenames and does not elevate.

## Licensing

Source is included for review and local builds. MIT is proposed for the app, pending the owner's explicit approval. No final open-source license has been applied. Microsoft runtime licenses are included in the Windows ZIP under `notices`.
