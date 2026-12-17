function Remove-ProjectFile
{
  [CmdletBinding(SupportsShouldProcess)]
  param(
    [Parameter(Mandatory, ValueFromPipeline)]
    [ValidateNotNullOrEmpty()]
    [string] $Path
  )

  process
  {
    $resolvedPath = Resolve-Path -LiteralPath $Path -ErrorAction Stop

    if ($PSCmdlet.ShouldProcess($resolvedPath.Path, 'Remove file'))
    {
      Remove-Item -LiteralPath $resolvedPath.Path -Force -ErrorAction Stop
    }
  }
}
