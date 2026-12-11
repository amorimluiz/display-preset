$scriptPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'display.ps1'
. $scriptPath

Describe 'Resolve-DisplayTarget' {
    It 'resolve wqhd para 2560x1440@160 com scaling Aspect' {
        $target = Resolve-DisplayTarget 'wqhd'
        $target.Name | Should Be 'wqhd'
        $target.Kind | Should Be 'Custom'
        $target.Width | Should Be 2560
        $target.Height | Should Be 1440
        $target.Refresh | Should Be 160
    }

    It 'resolve uw para 3440x1440@100 com scaling Aspect' {
        $target = Resolve-DisplayTarget 'uw'
        $target.Kind | Should Be 'Standard'
        $target.Width | Should Be 3440
        $target.Height | Should Be 1440
        $target.Refresh | Should Be 100
    }

    It 'aceita maiusculas' {
        $target = Resolve-DisplayTarget 'WQHD'
        $target.Width | Should Be 2560
    }

    It 'retorna nulo para help' {
        Resolve-DisplayTarget 'help' | Should Be $null
    }

    It 'retorna nulo para modo desconhecido' {
        Resolve-DisplayTarget 'bogus' | Should Be $null
    }

    It 'retorna nulo para entrada vazia' {
        Resolve-DisplayTarget '' | Should Be $null
    }
}

Describe 'Find-CustomDisplay' {
    $displays = @(
        [pscustomobject]@{ Index = 0; SourceWidth = 1440; SourceHeight = 1080; TimingWidth = 1920; TimingHeight = 1080; Refresh = 160 },
        [pscustomobject]@{ Index = 1; SourceWidth = 1920; SourceHeight = 1080; TimingWidth = 3440; TimingHeight = 1440; Refresh = 160 },
        [pscustomobject]@{ Index = 2; SourceWidth = 2560; SourceHeight = 1440; TimingWidth = 3440; TimingHeight = 1440; Refresh = 160 },
        [pscustomobject]@{ Index = 3; SourceWidth = 1920; SourceHeight = 1440; TimingWidth = 2560; TimingHeight = 1440; Refresh = 160 }
    )

    It 'encontra o modo 2560x1440@160' {
        $match = Find-CustomDisplay -Displays $displays -Width 2560 -Height 1440 -Refresh 160
        $match.Index | Should Be 2
    }

    It 'retorna nulo quando a resolucao nao existe' {
        Find-CustomDisplay -Displays $displays -Width 3440 -Height 1440 -Refresh 160 | Should Be $null
    }

    It 'retorna nulo quando a frequencia nao existe' {
        Find-CustomDisplay -Displays $displays -Width 2560 -Height 1440 -Refresh 120 | Should Be $null
    }

    It 'aceita diferenca de 1 Hz' {
        $near = @([pscustomobject]@{ Index = 7; SourceWidth = 2560; SourceHeight = 1440; TimingWidth = 3440; TimingHeight = 1440; Refresh = 159 })
        $match = Find-CustomDisplay -Displays $near -Width 2560 -Height 1440 -Refresh 160
        $match.Index | Should Be 7
    }
}

Describe 'Test-DisplayModeMatch' {
    It 'confirma resolucao e frequencia' {
        Test-DisplayModeMatch -Mode ([pscustomobject]@{ Width = 2560; Height = 1440; Refresh = 160 }) -Width 2560 -Height 1440 -Refresh 160 | Should Be $true
    }

    It 'rejeita resolucao diferente' {
        Test-DisplayModeMatch -Mode ([pscustomobject]@{ Width = 1920; Height = 1440; Refresh = 160 }) -Width 2560 -Height 1440 -Refresh 160 | Should Be $false
    }

    It 'aceita frequencia 1 Hz abaixo' {
        Test-DisplayModeMatch -Mode ([pscustomobject]@{ Width = 3440; Height = 1440; Refresh = 99 }) -Width 3440 -Height 1440 -Refresh 100 | Should Be $true
    }

    It 'rejeita modo nulo' {
        Test-DisplayModeMatch -Mode $null -Width 2560 -Height 1440 -Refresh 160 | Should Be $false
    }
}

Describe 'Get-DisplayScalingName' {
    It 'mapeia Aspect Ratio' {
        Get-DisplayScalingName -Scaling 5 | Should Be 'GPU Aspect Ratio'
    }

    It 'mapeia desconhecido' {
        Get-DisplayScalingName -Scaling 99 | Should Match 'desconhecido'
    }
}

Describe 'Get-DisplayChangeStatusText' {
    It 'mapeia sucesso' {
        Get-DisplayChangeStatusText -Code 0 | Should Match 'sucesso'
    }

    It 'mapeia modo nao suportado' {
        Get-DisplayChangeStatusText -Code -2 | Should Match 'suportado'
    }

    It 'mapeia rollback' {
        Get-DisplayChangeStatusText -Code -999 | Should Match 'restaurad|verifica'
    }

    It 'inclui o codigo bruto' {
        Get-DisplayChangeStatusText -Code -42 | Should Match '\-42'
    }
}

Describe 'Get-NvApiStatusText' {
    It 'mapeia sucesso' {
        Get-NvApiStatusText -Code 0 | Should Match 'sucesso'
    }

    It 'mapeia driver ocupado' {
        Get-NvApiStatusText -Code -108 | Should Match 'ocupado'
    }

    It 'mapeia rollback' {
        Get-NvApiStatusText -Code -999 | Should Match 'restaurad|verifica'
    }
}
