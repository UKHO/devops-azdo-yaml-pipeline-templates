BeforeAll {
  function Get-ProjectName
  {
    param(
      [Parameter(Mandatory)]
      [string] $Path
    )

    $config = Get-Content -Path $Path -Raw | ConvertFrom-Json
    $config.name
  }
}

Describe 'Get-ProjectName' {
  BeforeEach {
    $configPath = Join-Path $TestDrive 'project.json'
    @{ name = 'demo' } | ConvertTo-Json -Depth 3 | Set-Content -Path $configPath -Encoding UTF8
  }

  It 'reads the name from an isolated config file' {
    $configPath = Join-Path $TestDrive 'project.json'

    Get-ProjectName -Path $configPath | Should -Be 'demo'
  }
}
