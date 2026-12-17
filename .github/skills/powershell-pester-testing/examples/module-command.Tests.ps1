BeforeAll {
  $modulePath = Join-Path $PSScriptRoot '../src/MyModule/MyModule.psd1'

  if (Test-Path $modulePath)
  {
    Import-Module $modulePath -Force
  }
}

Describe 'Get-Widget' {
  It 'returns the requested widget by name' {
    $result = Get-Widget -Name 'alpha'

    $result.Name | Should -Be 'alpha'
  }
}
