@{
RootModule = 'FirstResponse.psm1'
ModuleVersion = '1.0.0'
GUID = '7d3e91a4-2c58-4b6f-8a17-e5c0b4f92d36'
Author = 'OneGTMLab'
CompanyName = 'OneGTMLab'
Copyright = '(c) 2026 OneGTMLab. MIT licensed.'
Description = 'First-response times from a CSV of received and responded timestamps: within SLA, late, waiting and breached counts, median, p90 and longest, oldest unanswered items. Offline.'
PowerShellVersion = '5.1'
FunctionsToExport = 'Get-FirstResponse'
CmdletsToExport = @()
VariablesToExport = @()
AliasesToExport = @()
PrivateData = @{
    PSData = @{
        Tags = 'sla', 'first-response', 'response-time', 'inbox', 'csv', 'gtm', 'onegtmlab'
        LicenseUri = 'https://github.com/jaizendra-netizen/first-response-sla-powershell/blob/main/LICENSE'
        ProjectUri = 'https://www.onegtmlab.dev/tool-directory/compare/reply-vs-woodpecker'
        ReleaseNotes = 'First release.'
    }
}
}
