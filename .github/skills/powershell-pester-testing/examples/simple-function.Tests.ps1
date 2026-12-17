BeforeAll {
  function ConvertTo-Greeting
  {
    param(
      [Parameter(Mandatory)]
      [string] $Name
    )

    "Hello, $Name"
  }
}

Describe 'ConvertTo-Greeting' {
  It 'returns a greeting for the supplied name' {
    ConvertTo-Greeting -Name 'PowerShell' | Should -Be 'Hello, PowerShell'
  }

  It 'handles several names' -TestCases @(
    @{ Name = 'Pester'; Expected = 'Hello, Pester' }
    @{ Name = 'Codex'; Expected = 'Hello, Codex' }
  ) {
    param(
      [string] $Name,
      [string] $Expected
    )

    ConvertTo-Greeting -Name $Name | Should -Be $Expected
  }
}
