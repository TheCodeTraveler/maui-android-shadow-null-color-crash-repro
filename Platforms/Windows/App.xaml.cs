namespace Repro.WinUI;

public partial class App : MauiWinUIApplication
{
	public App()
	{
		// First-chance too, because MAUI logs and swallows the exceptions of some async work, such as creating a shadow
		AppDomain.CurrentDomain.FirstChanceException += (_, e) =>
		{
			if (e.Exception is NullReferenceException)
			{
				ReproLog.Write($"FIRSTCHANCE {e.Exception.GetType().FullName}{Environment.NewLine}{Environment.StackTrace}");
			}
		};
		AppDomain.CurrentDomain.UnhandledException += (_, e) => ReproLog.Write($"UNHANDLED (AppDomain) {e.ExceptionObject}");
		UnhandledException += (_, e) => ReproLog.Write($"UNHANDLED (WinUI) {e.Exception}");

		InitializeComponent();
	}

	protected override MauiApp CreateMauiApp() => MauiProgram.CreateMauiApp();
}
