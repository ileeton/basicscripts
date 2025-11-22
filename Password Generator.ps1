# Generates a random password of specified length
function New-RandomPassword {
    param(
        [int]$Length = 12
    )
    $chars = ('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#$%^&*()').ToCharArray()
    -join (
        1..$Length | ForEach-Object {
            $idx = Get-Random -Minimum 0 -Maximum $chars.Length
            $chars[$idx]
        }
    )
}

# Example usage:
$password = New-RandomPassword -Length 16
Write-Output $password