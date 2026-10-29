# Windows RDP: Using two monitors out of three

A brief instruction for running a Windows Remote Desktop on exactly two of the three selected monitors.

## Operating configuration

Save it `.rdp`-The file must have parameters:

```text
screen mode id:i:2
use multimon:i:1
selectedmonitors:s:0,2
full address:s:192.168.100.133:33333
```

Assignment of parameters:

- `screen mode id:i:2` - full screen mode;
- `use multimon:i:1` - the multi-monitoring regime;
- `selectedmonitors:s:0,2` - Use only monitors with internal IDs `0` and `2`;
- first-id `selectedmonitors` becomes the main monitor of the remote session;
- `full address` The address and port of the remote computer.

Meanings `desktopwidth`, `desktopheight` and `winposstr` You can leave it in a file: in full-screen multi-monitor mode, they do not interfere with the choice of displays.

## Setting up

1. On the client computer, output the internal IDs of connected monitors:

   ```powershell
   mstsc.exe /l
   ```

2. Do not focus only on the numbers in `Settings -> System -> Display`: ID from `mstsc.exe /l` Maybe they don't match.
3. Open `mstsc`, Configure the connection and save it through `Show Options -> Save As`.
4. Open the saved `.rdp`-File in the text editor and add or correct:

   ```text
   use multimon:i:1
   selectedmonitors:s:0,2
   ```

5. Completely close the previously opened RDP windows and start the connection through the modified `.rdp`-File.

## Important limitation of the location of monitors

Selected monitors should touch the circuit `Settings -> System -> Display`. If the screens have IDs `0` and `2` When separated by a third screen, the RDP can open a remote session on only one monitor.

If only one screen is used:

1. Check the ID command `mstsc.exe /l`.
2. Check that the rectangles of the two selected displays are in contact with the Windows schema.
3. Temporarily delete the line `selectedmonitors` leave `use multimon:i:1`.
4. Reset the connection:
   - If all three monitors are involved, the multi-monitor mode works, and the problem is in the ID or location of the selected pair;
   - If one monitor is still in use, check the remote computer's policy limiting the maximum number of RDP displays.

## Security Warning When Connecting

Window `Untrusted remote connection` publisher `Unknown publisher` Normal for self-created and unsigned digital signatures `.rdp`-file.

You can connect if the following conditions are met at the same time:

- address `192.168.100.133:33333` expected;
- It is a trusted computer in a local network;
- `.rdp`-the file is created or verified by the owner of the connection;
- The account indicated in the window is actually intended for this remote computer.

Address `192.168.100.133` It refers to a private local IPv4 network, but the private address itself does not confirm the authenticity of the remote computer.

## Redirecting local resources

The parameters below allow the remote computer to use the client’s resources:

```text
redirectprinters:i:1
redirectsmartcards:i:1
redirectwebauthn:i:1
redirectclipboard:i:1
drivestoredirect:s:
```

Practical version:

- leave out `redirectclipboard:i:1`, If you need to exchange text and files through the clipboard;
- disable printers, smart cards and WebAuthn if they are not in use;
- idleness `drivestoredirect:s:` This means that the local drives are not redirected.

Changes to the security alert boxes are valid only for the current connection start. To configure constantly, change the appropriate settings in `.rdp`-file.

## Reference

- [Supported Properties of RDP](https://learn.microsoft.com/en-us/azure/virtual-desktop/rdp-properties)
- [The parameters of the mstsc command](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/mstsc)
