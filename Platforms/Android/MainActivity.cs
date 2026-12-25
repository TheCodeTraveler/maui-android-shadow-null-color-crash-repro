using Android.App;
using Android.Content.PM;
using Android.OS;

namespace Repro;

[Activity(Name = "com.example.shadowrepro.MainActivity", Exported = true, Theme = "@style/Maui.SplashTheme", MainLauncher = true, LaunchMode = LaunchMode.SingleTop, ConfigurationChanges = ConfigChanges.ScreenSize | ConfigChanges.Orientation | ConfigChanges.UiMode | ConfigChanges.ScreenLayout | ConfigChanges.SmallestScreenSize | ConfigChanges.Density)]
public class MainActivity : MauiAppCompatActivity
{
	protected override void OnCreate(Bundle? savedInstanceState)
	{
		// The window is created inside base.OnCreate
		App.Case = Intent?.GetStringExtra("case") ?? App.Case;
		base.OnCreate(savedInstanceState);
	}
}
