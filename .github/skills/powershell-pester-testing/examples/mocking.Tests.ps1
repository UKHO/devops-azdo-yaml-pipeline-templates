BeforeAll {
  function Get-ProjectConfig
  {
    param(
      [Parameter(Mandatory)]
      [string] $Path
    )

    Get-Content -Path $Path -Raw | ConvertFrom-Json
  }
}

Describe 'Get-ProjectConfig' {
  It 'reads and parses project configuration' {
    Mock Get-Content {
      '{ "name": "demo", "enabled": true }'
    } -ParameterFilter {
      $Path -eq './project.json' -and $Raw
    }

    $config = Get-ProjectConfig -Path './project.json'

    $config.name | Should -Be 'demo'
    $config.enabled | Should -BeTrue
    Should -Invoke Get-Content -Times 1 -Exactly -ParameterFilter {
      $Path -eq './project.json' -and $Raw
    }
  }
}
