# Security

WinUndo writes to the registry, so a bad tweak can matter. If you find a tweak that does more than its file says, or an engine bug that can write outside the paths in a tweak file, please report it privately through GitHub's "Report a vulnerability" button on the Security tab rather than a public issue.

Tweak files are loaded with `Import-PowerShellDataFile`, which does not run code.
