function Assign-UpdateRings {
    param (
        [Parameter(Mandatory=$true)]
        [string]$accesstoken,
        [Parameter(Mandatory=$true)]
        [string]$PolicyName,
        [Parameter(Mandatory=$true)]
        [PSCustomObject]$Group,
        [Parameter(Mandatory=$true)]
        [ValidateSet("Included","Excluded")]
        [string]$AssignmentType
    )

    # Get Device Configuration Policy
    $graphApiVersion = "beta"
    $uri = "https://graph.microsoft.com/$graphApiVersion/deviceManagement/deviceConfigurations?`$filter=displayName eq '$PolicyName'"
    $headers = @{
        "Authorization" = "Bearer $accesstoken"
    }

    try {
        $DCP = (Invoke-RestMethod -Uri $uri -Method Get -Headers $headers).value

        if($DCP) {
            $Assignment = Add-DeviceConfigurationPolicyAssignment -ConfigurationPolicyId $DCP.id -TargetGroupId $Group.id -AssignmentType $AssignmentType -AccessToken $accesstoken
            Write-Verbose "Assigned '$($Group.Name)' to $($DCP.displayName)/$($DCP.id)"
        } else {
            Write-Error "Can't find Device Configuration Policy with name '$PolicyName'..."
        }
    }
    catch {
        Write-Error "Error retrieving policy: $($_.Exception.Message)"
    }
}

$Rings = @{
    'Pilot Ring' = @{
        Group = $pilotgrp
        AssignmentType = 'Included'
    }
    'Preview Ring' = @{
        Group = $previewgrp
        AssignmentType = 'Included'
    }
    'VIP Channel' = @{
        Group = $vipgrp
        AssignmentType = 'Included'
    }
    'Broad Ring' = @{
        Group = $vipgrp
        AssignmentType = 'Excluded'
    }
}

# NOTE: You need to set $accesstoken before running this script
# Example: $accesstoken = "your_access_token_here"

foreach ($RingName in $Rings.Keys) {
    Assign-UpdateRings -accesstoken $accesstoken -PolicyName $RingName -Group $Rings[$RingName].Group -AssignmentType $Rings[$RingName].AssignmentType
}

# For Broad Ring, additional groups are excluded
if ($Rings['Broad Ring']) {
    Assign-UpdateRings -accesstoken $accesstoken -PolicyName 'Broad Ring' -Group $pilotgrp -AssignmentType 'Excluded'
    Assign-UpdateRings -accesstoken $accesstoken -PolicyName 'Broad Ring' -Group $previewgrp -AssignmentType 'Excluded'
    Assign-UpdateRings -accesstoken $accesstoken -PolicyName 'Broad Ring' -Group $autopilotgrp -AssignmentType 'Included'
}
