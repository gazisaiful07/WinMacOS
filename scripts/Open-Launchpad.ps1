#Requires -Version 5.1
[CmdletBinding()]
param([switch]$ValidateOnly,[switch]$Resident,[int]$OwnerPid=0)
$ErrorActionPreference = 'Stop'
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') { throw 'Launch with Windows PowerShell -STA.' }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
if (-not ('WinMacOS.LaunchpadShell' -as [type])) {
    Add-Type -ReferencedAssemblies @([Windows.Media.Imaging.BitmapSource].Assembly.Location,[Windows.Int32Rect].Assembly.Location) -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows;
using System.Windows.Interop;
using System.Windows.Media.Imaging;
namespace WinMacOS {
    public static class LaunchpadShell {
        [StructLayout(LayoutKind.Sequential)]
        private struct SIZE { public int cx, cy; }
        [ComImport, Guid("bcc18b79-ba16-442f-80c4-8a59c30c463b"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        private interface IShellItemImageFactory {
            [PreserveSig] int GetImage(SIZE size, uint flags, out IntPtr bitmap);
        }
        [DllImport("shell32.dll", CharSet=CharSet.Unicode, PreserveSig=true)]
        private static extern int SHCreateItemFromParsingName(string path, IntPtr bind, ref Guid iid,
            [MarshalAs(UnmanagedType.Interface)] out IShellItemImageFactory factory);
        [DllImport("gdi32.dll")] private static extern bool DeleteObject(IntPtr h);
        [DllImport("user32.dll", CharSet=CharSet.Unicode)]
        private static extern bool SystemParametersInfo(uint action, uint length, StringBuilder buffer, uint flags);
        public static string Wallpaper() {
            var path = new StringBuilder(32768);
            return SystemParametersInfo(0x73, (uint)path.Capacity, path, 0) ? path.ToString() : "";
        }
        public static BitmapSource Icon(string target) {
            IShellItemImageFactory factory = null;
            IntPtr bmp = IntPtr.Zero;
            try {
                Guid id = typeof(IShellItemImageFactory).GUID;
                if (SHCreateItemFromParsingName(target, IntPtr.Zero, ref id, out factory) < 0 || factory == null) return null;
                // SIIGBF_ICONONLY | SIIGBF_BIGGERSIZEOK, never ask for document thumbnails.
                if (factory.GetImage(new SIZE { cx=128, cy=128 }, 0x5, out bmp) < 0 || bmp == IntPtr.Zero) return null;
                var image = Imaging.CreateBitmapSourceFromHBitmap(bmp, IntPtr.Zero, Int32Rect.Empty,
                    BitmapSizeOptions.FromEmptyOptions());
                image.Freeze();
                return image;
            } catch { return null; }
            finally {
                if (bmp != IntPtr.Zero) DeleteObject(bmp);
                if (factory != null) Marshal.ReleaseComObject(factory);
            }
        }
    }
}
'@
}
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
 xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="WinMacOS Launchpad" WindowStyle="None" ResizeMode="NoResize"
 WindowStartupLocation="Manual" ShowInTaskbar="False" Topmost="True"
 Background="#172538" FontFamily="Segoe UI" UseLayoutRounding="True"
 TextOptions.TextFormattingMode="Display">
 <Window.Resources>
   <Style TargetType="Button" x:Key="Tile">
     <Setter Property="Background" Value="Transparent"/>
     <Setter Property="Foreground" Value="White"/>
     <Setter Property="BorderThickness" Value="0"/>
     <Setter Property="Width" Value="150"/>
     <Setter Property="Height" Value="132"/>
     <Setter Property="Margin" Value="4"/>
     <Setter Property="Cursor" Value="Hand"/>
     <Setter Property="Template">
       <Setter.Value>
         <ControlTemplate TargetType="Button">
           <Border x:Name="Surface" Background="{TemplateBinding Background}" CornerRadius="18"
                   BorderThickness="1" BorderBrush="Transparent" Padding="5">
             <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
           </Border>
           <ControlTemplate.Triggers>
             <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Surface" Property="Background" Value="#35FFFFFF"/></Trigger>
             <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Surface" Property="BorderBrush" Value="#CCFFFFFF"/></Trigger>
             <Trigger Property="IsPressed" Value="True"><Setter TargetName="Surface" Property="Opacity" Value=".65"/></Trigger>
           </ControlTemplate.Triggers>
         </ControlTemplate>
       </Setter.Value>
     </Setter>
   </Style>
   <Style x:Key="PageDot" TargetType="Button">
     <Setter Property="Width" Value="24"/><Setter Property="Height" Value="30"/>
     <Setter Property="Background" Value="Transparent"/><Setter Property="BorderThickness" Value="0"/>
     <Setter Property="Cursor" Value="Hand"/>
     <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
       <Grid Background="Transparent">
         <Ellipse x:Name="Dot" Width="8" Height="8" Fill="#70FFFFFF"/>
       </Grid>
       <ControlTemplate.Triggers>
         <DataTrigger Binding="{Binding Active}" Value="True"><Setter TargetName="Dot" Property="Fill" Value="White"/><Setter TargetName="Dot" Property="Width" Value="11"/><Setter TargetName="Dot" Property="Height" Value="11"/></DataTrigger>
         <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Dot" Property="Fill" Value="White"/></Trigger>
         <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Dot" Property="Stroke" Value="#80C9FF"/><Setter TargetName="Dot" Property="StrokeThickness" Value="2"/></Trigger>
       </ControlTemplate.Triggers>
     </ControlTemplate></Setter.Value></Setter>
   </Style>
   <Style x:Key="PageArrow" TargetType="Button">
     <Setter Property="Background" Value="Transparent"/><Setter Property="Foreground" Value="White"/>
     <Setter Property="BorderThickness" Value="0"/><Setter Property="FontSize" Value="20"/>
     <Setter Property="Width" Value="38"/><Setter Property="Height" Value="30"/><Setter Property="Cursor" Value="Hand"/>
     <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
       <Border x:Name="Surface" Background="Transparent" CornerRadius="12"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
       <ControlTemplate.Triggers>
         <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Surface" Property="Background" Value="#35FFFFFF"/></Trigger>
         <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Surface" Property="Opacity" Value=".25"/></Trigger>
         <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Surface" Property="Background" Value="#35FFFFFF"/></Trigger>
       </ControlTemplate.Triggers>
     </ControlTemplate></Setter.Value></Setter>
   </Style>
 </Window.Resources>
 <Grid ClipToBounds="True">
   <Grid.Background>
     <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
       <GradientStop Color="#253C63" Offset="0"/><GradientStop Color="#6C527F" Offset=".48"/><GradientStop Color="#142C41" Offset="1"/>
     </LinearGradientBrush>
   </Grid.Background>
   <Image x:Name="Wallpaper" Stretch="UniformToFill" IsHitTestVisible="False" RenderTransformOrigin=".5,.5">
     <Image.RenderTransform><ScaleTransform ScaleX="1.07" ScaleY="1.07"/></Image.RenderTransform>
     <Image.Effect><BlurEffect Radius="32" RenderingBias="Performance"/></Image.Effect>
   </Image>
   <Border x:Name="Tint" Background="#860C1224" IsHitTestVisible="False"/>
   <Grid x:Name="Content" Margin="36,32,36,22" Opacity="0">
     <Grid.RowDefinitions>
       <RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/>
     </Grid.RowDefinitions>
     <Grid Grid.Row="0" Margin="0,0,0,20">
       <StackPanel HorizontalAlignment="Center" Width="340">
         <Border x:Name="SearchSurface" CornerRadius="17" BorderBrush="#66FFFFFF" BorderThickness="1" Background="#36FFFFFF" Padding="13,8">
           <DockPanel>
             <TextBlock Text="&#xE721;" FontFamily="Segoe MDL2 Assets" Foreground="White" FontSize="17" VerticalAlignment="Center" Margin="0,0,10,0"/>
             <Grid>
               <TextBlock x:Name="Hint" Text="Search apps" Foreground="#BBFFFFFF" VerticalAlignment="Center" IsHitTestVisible="False" FontSize="15"/>
               <TextBox x:Name="Search" FontSize="15" Background="Transparent" Foreground="White" CaretBrush="White" BorderThickness="0" Padding="0" AutomationProperties.Name="Search apps"/>
             </Grid>
           </DockPanel>
         </Border>
       </StackPanel>
       <Button x:Name="Dismiss" HorizontalAlignment="Left" VerticalAlignment="Center"
         Width="18" Height="18" Cursor="Hand" AutomationProperties.Name="Close Launchpad" ToolTip="Close (Esc)">
         <Button.Template>
           <ControlTemplate TargetType="Button">
             <Grid Background="Transparent">
               <Ellipse x:Name="Circle" Fill="#FF5F57" Stroke="#32000000" StrokeThickness="1"/>
               <Path x:Name="Cross" Data="M 5,5 L 13,13 M 13,5 L 5,13" Stroke="#801C16"
                     StrokeThickness="1.4" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
                     Visibility="Collapsed" IsHitTestVisible="False"/>
             </Grid>
             <ControlTemplate.Triggers>
               <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Cross" Property="Visibility" Value="Visible"/></Trigger>
               <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Cross" Property="Visibility" Value="Visible"/><Setter TargetName="Circle" Property="Stroke" Value="White"/></Trigger>
               <Trigger Property="IsPressed" Value="True"><Setter TargetName="Circle" Property="Fill" Value="#D94740"/></Trigger>
             </ControlTemplate.Triggers>
           </ControlTemplate>
         </Button.Template>
       </Button>
     </Grid>
     <Viewbox Grid.Row="1" Stretch="Uniform" StretchDirection="Both" MaxWidth="1340" HorizontalAlignment="Center" VerticalAlignment="Center">
       <ItemsControl x:Name="Apps" Width="1106" Height="700" HorizontalAlignment="Center">
         <ItemsControl.ItemsPanel>
           <ItemsPanelTemplate><UniformGrid Columns="7" Rows="5"/></ItemsPanelTemplate>
         </ItemsControl.ItemsPanel>
         <ItemsControl.ItemTemplate>
           <DataTemplate>
             <Button Style="{StaticResource Tile}" Tag="{Binding Target}" ToolTip="{Binding Name}" AutomationProperties.Name="{Binding Name}">
               <StackPanel Width="140">
                 <Grid Width="72" Height="72" HorizontalAlignment="Center">
                   <Border Background="#457CA2D9" CornerRadius="16">
                     <Border.Style><Style TargetType="Border"><Style.Triggers>
                       <DataTrigger Binding="{Binding HasIcon}" Value="True"><Setter Property="Visibility" Value="Collapsed"/></DataTrigger>
                     </Style.Triggers></Style></Border.Style>
                     <TextBlock Text="{Binding Initial}" FontSize="30" FontWeight="SemiBold" Foreground="White" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                   </Border>
                   <Image Source="{Binding Icon}" Stretch="Uniform" SnapsToDevicePixels="True"/>
                 </Grid>
                 <TextBlock Text="{Binding Name}" Foreground="White" FontSize="14" TextAlignment="Center" TextTrimming="CharacterEllipsis" TextWrapping="Wrap" MaxHeight="34" Margin="0,9,0,0"/>
               </StackPanel>
             </Button>
           </DataTemplate>
         </ItemsControl.ItemTemplate>
       </ItemsControl>
     </Viewbox>
     <StackPanel Grid.Row="2" HorizontalAlignment="Center" Margin="0,8,0,0">
       <StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
         <Button x:Name="Previous" Content="&#x2039;" Style="{StaticResource PageArrow}" AutomationProperties.Name="Previous page"/>
         <ItemsControl x:Name="Pages">
           <ItemsControl.ItemsPanel><ItemsPanelTemplate><StackPanel Orientation="Horizontal"/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
           <ItemsControl.ItemTemplate><DataTemplate>
             <Button Style="{StaticResource PageDot}" Tag="{Binding Index}" AutomationProperties.Name="{Binding Label}" ToolTip="{Binding Label}"/>
           </DataTemplate></ItemsControl.ItemTemplate>
         </ItemsControl>
         <Button x:Name="Next" Content="&#x203A;" Style="{StaticResource PageArrow}" AutomationProperties.Name="Next page"/>
       </StackPanel>
       <TextBlock x:Name="Count" Foreground="#CCFFFFFF" FontSize="12" TextAlignment="Center"/>
       <TextBlock Text="Esc to close" Foreground="#99FFFFFF" FontSize="11" Margin="0,5,0,0" TextAlignment="Center"/>
     </StackPanel>
   </Grid>
 </Grid>
</Window>
'@
$reader=[System.Xml.XmlNodeReader]::new($xaml)
try { $window=[Windows.Markup.XamlReader]::Load($reader) } finally { $reader.Dispose() }
$ui=@{}
foreach ($name in 'Wallpaper','Tint','Content','Search','Hint','Dismiss','Apps','Count','Pages','Previous','Next') {
    $ui[$name]=$window.FindName($name)
    if ($null -eq $ui[$name]) { throw "Missing Launchpad control: $name" }
}
if ($ValidateOnly) { Write-Host 'Launchpad XAML and Shell helper loaded. No desktop changes.'; return }
$mutexName=if ($Resident) { "Local\WinMacOS.Launchpad.Resident.$OwnerPid" } else { 'Local\WinMacOS.FullscreenLaunchpad' }
$mutex=[Threading.Mutex]::new($false,$mutexName)
$owned=$false
$signal=$null
$owner=$null
$timer=$null
try {
    try { $owned=$mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $owned=$true }
    if (-not $owned) { return }
    if ($Resident) {
        if ($OwnerPid -le 0) { throw 'Resident mode requires its hotkey owner process.' }
        $owner=[Diagnostics.Process]::GetProcessById($OwnerPid)
        $signal=[Threading.EventWaitHandle]::OpenExisting("Local\WinMacOS.Launchpad.Toggle.$OwnerPid")
    }
    $window.Left=0
    $window.Top=0
    $window.Width=[Windows.SystemParameters]::PrimaryScreenWidth
    $window.Height=[Windows.SystemParameters]::PrimaryScreenHeight
    $light=(Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name AppsUseLightTheme -ErrorAction SilentlyContinue).AppsUseLightTheme
    if ($light -eq 1) { $ui.Tint.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#6666758A') }
    if ([Windows.SystemParameters]::HighContrast) {
        $ui.Tint.Background=[Windows.Media.Brushes]::Black
    } else {
        try {
            $wall=[WinMacOS.LaunchpadShell]::Wallpaper()
            if (-not (Test-Path -LiteralPath $wall -PathType Leaf)) { $wall=Join-Path $env:APPDATA 'Microsoft\Windows\Themes\TranscodedWallpaper' }
            if (Test-Path -LiteralPath $wall -PathType Leaf) {
                $bitmap=New-Object Windows.Media.Imaging.BitmapImage
                $bitmap.BeginInit()
                $bitmap.CacheOption=[Windows.Media.Imaging.BitmapCacheOption]::OnLoad
                $bitmap.DecodePixelWidth=1200
                $bitmap.UriSource=[uri]$wall
                $bitmap.EndInit()
                $bitmap.Freeze()
                $ui.Wallpaper.Source=$bitmap
            }
        } catch { Write-Verbose "Wallpaper unavailable: $_" }
    }
    $catalog=@(foreach ($app in (Get-StartApps -ErrorAction Stop | Sort-Object Name,AppID -Unique)) {
        if (-not $app.Name -or -not $app.AppID -or $app.AppID -match '["\r\n]') { continue }
        $target='shell:AppsFolder\'+$app.AppID
        $icon=[WinMacOS.LaunchpadShell]::Icon($target)
        [pscustomobject]@{ Name=[string]$app.Name; Target=$target; Icon=$icon; HasIcon=($null -ne $icon); Initial=$app.Name.Substring(0,1).ToUpperInvariant() }
    })
    # Keep help/manual/document shortcuts searchable, but omit them from the default pages.
    $state=@{ Target=$null; Closing=$false; Filtered=@(); Page=0; PageSize=35; PageCount=1; Stopping=$false }
    function Show-LaunchpadPage([int]$Index) {
        $state.PageCount=[Math]::Max(1,[int][Math]::Ceiling($state.Filtered.Count / [double]$state.PageSize))
        $state.Page=[Math]::Min($state.PageCount-1,[Math]::Max(0,$Index))
        $ui.Apps.ItemsSource=@($state.Filtered | Select-Object -Skip ($state.Page*$state.PageSize) -First $state.PageSize)
        $ui.Pages.ItemsSource=@(for ($i=0; $i -lt $state.PageCount; $i++) {
            [pscustomobject]@{ Index=$i; Active=($i -eq $state.Page); Label="Page $($i+1)" }
        })
        $ui.Previous.IsEnabled=($state.Page -gt 0)
        $ui.Next.IsEnabled=($state.Page -lt ($state.PageCount-1))
        $ui.Count.Text=if ($state.Filtered.Count) { "Page $($state.Page+1) of $($state.PageCount)  |  $($state.Filtered.Count) apps" } else { 'No matching apps' }
    }
    function Refresh-Launchpad {
        $query=$ui.Search.Text.Trim()
        $state.Filtered=@($catalog | Where-Object {
            if ($query.Length -gt 0) { $_.Name.IndexOf($query,[StringComparison]::OrdinalIgnoreCase) -ge 0 }
            else { $_.Name -notmatch '(?i)^(documentation|license|learn more|install notes|readme|configuring your system|avro keyboard on the web)$|\b(help|manual|guide|release notes|readme|uninstall)$' }
        })
        $ui.Hint.Visibility=if ($ui.Search.Text.Length -eq 0) { 'Visible' } else { 'Collapsed' }
        Show-LaunchpadPage 0
    }
    function Complete-LaunchpadClose {
        if ($Resident) {
            $window.Hide()
            $ui.Content.BeginAnimation([Windows.UIElement]::OpacityProperty,$null)
            $ui.Content.Opacity=0
            $target=$state.Target
            $state.Target=$null
            $state.Closing=$false
            if ($target -and $target -match '^shell:AppsFolder\\[^"\r\n]+$') {
                Start-Process -FilePath explorer.exe -ArgumentList ('"'+$target+'"')
            }
        } else { $window.Close() }
    }
    function Close-Launchpad([string]$Target) {
        if ($state.Closing) { return }
        $state.Closing=$true
        $state.Target=$Target
        if (-not [Windows.SystemParameters]::ClientAreaAnimation) { Complete-LaunchpadClose; return }
        $fade=New-Object Windows.Media.Animation.DoubleAnimation
        $fade.From=1; $fade.To=0
        $fade.Duration=[Windows.Duration]::new([TimeSpan]::FromMilliseconds(120))
        $fade.Add_Completed({ Complete-LaunchpadClose })
        $ui.Content.BeginAnimation([Windows.UIElement]::OpacityProperty,$fade)
    }
    $ui.Search.Add_TextChanged({ Refresh-Launchpad })
    $ui.Dismiss.Add_Click({ Close-Launchpad })
    $ui.Previous.Add_Click({ Show-LaunchpadPage ($state.Page-1) })
    $ui.Next.Add_Click({ Show-LaunchpadPage ($state.Page+1) })
    $ui.Pages.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent,
        [Windows.RoutedEventHandler]{ param($sender,$e)
            if ($e.Source -is [Windows.Controls.Button] -and $null -ne $e.Source.Tag) { Show-LaunchpadPage ([int]$e.Source.Tag) }
        })
    $window.Add_PreviewMouseWheel({ param($sender,$e)
        if ($e.Delta -ne 0) { Show-LaunchpadPage ($state.Page-[Math]::Sign($e.Delta)); $e.Handled=$true }
    })
    $ui.Apps.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent,
        [Windows.RoutedEventHandler]{ param($sender,$e)
            if ($e.Source -is [Windows.Controls.Button] -and $e.Source.Tag) { Close-Launchpad ([string]$e.Source.Tag) }
        })
    $window.Add_PreviewKeyDown({ param($sender,$e)
        if ($e.Key -eq 'Escape') { $e.Handled=$true; Close-Launchpad }
        elseif ($e.Key -eq 'PageDown') { $e.Handled=$true; Show-LaunchpadPage ($state.Page+1) }
        elseif ($e.Key -eq 'PageUp') { $e.Handled=$true; Show-LaunchpadPage ($state.Page-1) }
        elseif ($e.Key -eq 'Enter' -and $ui.Search.IsKeyboardFocused -and $state.Filtered.Count) {
            $e.Handled=$true; Close-Launchpad ([string]$state.Filtered[$state.Page*$state.PageSize].Target)
        }
    })
    function Animate-LaunchpadOpen {
        [void]$window.Activate()
        [void]$ui.Search.Focus()
        if ([Windows.SystemParameters]::ClientAreaAnimation) {
            $fade=New-Object Windows.Media.Animation.DoubleAnimation
            $fade.From=0; $fade.To=1
            $fade.Duration=[Windows.Duration]::new([TimeSpan]::FromMilliseconds(180))
            $ui.Content.BeginAnimation([Windows.UIElement]::OpacityProperty,$fade)
        } else { $ui.Content.Opacity=1 }
    }
    function Show-ResidentLaunchpad {
        if ($state.Closing) { return }
        if ($ui.Search.Text.Length) { $ui.Search.Text='' }
        elseif ($state.Page -ne 0) { Show-LaunchpadPage 0 }
        $ui.Content.BeginAnimation([Windows.UIElement]::OpacityProperty,$null)
        $ui.Content.Opacity=0
        $window.Show()
        Animate-LaunchpadOpen
    }
    Refresh-Launchpad
    if ($Resident) {
        # The normal red button and Escape hide the resident window.
        # An OS-level close (Alt+F4) exits cleanly; the hotkey restarts it if needed.
        $window.Add_Closed({
            if ($null -ne $timer) { $timer.Stop() }
            [Windows.Threading.Dispatcher]::CurrentDispatcher.BeginInvokeShutdown([Windows.Threading.DispatcherPriority]::Normal)
        })
        $timer=[Windows.Threading.DispatcherTimer]::new()
        $timer.Interval=[TimeSpan]::FromMilliseconds(40)
        $timer.Add_Tick({
            if ($owner.HasExited) {
                $state.Stopping=$true
                $timer.Stop()
                $window.Close()
                [Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown()
                return
            }
            if ($signal.WaitOne(0)) {
                if ($window.IsVisible) { Close-Launchpad }
                else { Show-ResidentLaunchpad }
            }
        })
        $timer.Start()
        [Windows.Threading.Dispatcher]::Run()
        return
    }
    $window.Add_ContentRendered({ Animate-LaunchpadOpen })
    [void]$window.ShowDialog()
    if ($state.Target -and $state.Target -match '^shell:AppsFolder\\[^"\r\n]+$') {
        Start-Process -FilePath explorer.exe -ArgumentList ('"'+$state.Target+'"')
    }
} finally {
    if ($null -ne $timer) { $timer.Stop() }
    if ($null -ne $signal) { $signal.Dispose() }
    if ($null -ne $owner) { $owner.Dispose() }
    if ($owned) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
