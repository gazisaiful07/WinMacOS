#Requires -Version 5.1
function Add-WinMacWindowChrome([System.Windows.Window]$Window) {
    # High contrast users retain the original accessible Windows title bar.
    if ([System.Windows.SystemParameters]::HighContrast) { return }
    $body=$Window.Content
    $Window.Content=$null
    $Window.WindowStyle=[System.Windows.WindowStyle]::None
    $Window.ResizeMode=[System.Windows.ResizeMode]::CanResize
    $chrome=New-Object System.Windows.Shell.WindowChrome
    $chrome.CaptionHeight=40
    $chrome.ResizeBorderThickness=[System.Windows.Thickness]::new(6)
    $chrome.GlassFrameThickness=[System.Windows.Thickness]::new(0)
    $chrome.CornerRadius=[System.Windows.CornerRadius]::new(0)
    $chrome.UseAeroCaptionButtons=$false
    [System.Windows.Shell.WindowChrome]::SetWindowChrome($Window,$chrome)
    $root=New-Object System.Windows.Controls.DockPanel
    $bar=New-Object System.Windows.Controls.Grid
    $bar.Height=40
    $bar.Background=[System.Windows.Media.BrushConverter]::new().ConvertFromString('#E5EBF4')
    $title=New-Object System.Windows.Controls.TextBlock
    $title.Text=$Window.Title
    $title.FontSize=12
    $title.FontWeight=[System.Windows.FontWeights]::SemiBold
    $title.HorizontalAlignment='Center'
    $title.VerticalAlignment='Center'
    [void]$bar.Children.Add($title)
    $controls=New-Object System.Windows.Controls.StackPanel
    $controls.Orientation='Horizontal'
    $controls.HorizontalAlignment='Left'
    $controls.VerticalAlignment='Center'
    $controls.Margin=[System.Windows.Thickness]::new(14,0,0,0)
    [System.Windows.Shell.WindowChrome]::SetIsHitTestVisibleInChrome($controls,$true)
    $buttonTemplate=[System.Windows.Markup.XamlReader]::Parse(@'
<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="Button">
  <Border x:Name="Dot" Background="{TemplateBinding Background}" BorderBrush="#66000000" BorderThickness="1" CornerRadius="20">
    <ContentPresenter x:Name="Glyph" HorizontalAlignment="Center" VerticalAlignment="Center" Opacity="0"/>
  </Border>
  <ControlTemplate.Triggers>
    <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Glyph" Property="Opacity" Value="1"/></Trigger>
    <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Glyph" Property="Opacity" Value="1"/><Setter TargetName="Dot" Property="BorderBrush" Value="#FF183C70"/></Trigger>
  </ControlTemplate.Triggers>
</ControlTemplate>
'@)
    foreach ($spec in @(@{Name='Close';Color='#FF5F57';Glyph=[char]0x00D7},@{Name='Minimize';Color='#FEBC2E';Glyph=[char]0x2212},@{Name='Maximize or restore';Color='#28C840';Glyph=[char]0x002B})) {
        $button=New-Object System.Windows.Controls.Button
        $button.Style=$null
        $button.Template=$buttonTemplate
        $button.Width=15;$button.Height=15;$button.MinHeight=0;$button.MinWidth=0
        $button.Margin=[System.Windows.Thickness]::new(0,0,8,0)
        $button.Padding=[System.Windows.Thickness]::new(0)
        $button.Background=[System.Windows.Media.BrushConverter]::new().ConvertFromString($spec.Color)
        $button.Foreground=[System.Windows.Media.Brushes]::Black
        $button.Content=[string]$spec.Glyph
        $button.FontSize=12
        $button.ToolTip=$spec.Name
        [System.Windows.Automation.AutomationProperties]::SetName($button,$spec.Name)
        [System.Windows.Shell.WindowChrome]::SetIsHitTestVisibleInChrome($button,$true)
        switch ($spec.Name) {
            'Close' { $button.Add_Click({$Window.Close()}.GetNewClosure()) }
            'Minimize' { $button.Add_Click({$Window.WindowState=[System.Windows.WindowState]::Minimized}.GetNewClosure()) }
            default { $button.Add_Click({if($Window.WindowState -eq [System.Windows.WindowState]::Maximized){$Window.WindowState=[System.Windows.WindowState]::Normal}else{$Window.WindowState=[System.Windows.WindowState]::Maximized}}.GetNewClosure()) }
        }
        [void]$controls.Children.Add($button)
    }
    [void]$bar.Children.Add($controls)
    [System.Windows.Controls.DockPanel]::SetDock($bar,[System.Windows.Controls.Dock]::Top)
    [void]$root.Children.Add($bar)
    [void]$root.Children.Add($body)
    $Window.Content=$root
}
