function qs --description 'Enforce single-instance Quickshell'
    set -l subcommands list ipc kill log msg
    
    # Allow management/IPC subcommands through normally
    if test (count $argv) -gt 0; and contains -- $argv[1] $subcommands
        command qs $argv
        return $status
    end
    
    # Block launching a new shell if one is already running
    if pgrep -x qs >/dev/null
        echo "Error: An active Quickshell session is already running." >&2
        return 1
    end
    
    command qs $argv
end
