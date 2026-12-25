namespace Repro;

public static class MauiProgram
{
	public static MauiApp CreateMauiApp() => MauiApp.CreateBuilder().UseMauiApp<App>().Build();
}

public class App : Application
{
	// CI picks the case; a plain run shows the bug
	public static string Case { get; set; } = Environment.GetEnvironmentVariable("REPRO_CASE") ?? "null-color";

	protected override Window CreateWindow(IActivationState? activationState) => new(CreatePage());

	static ContentPage CreatePage()
	{
		var card = CreateCard(Case);
		card.Padding = 20;
		card.Content = new Label { Text = Case };

		var page = new ContentPage { Content = new VerticalStackLayout { Padding = 40, Children = { card } } };
		page.Loaded += async (_, _) =>
		{
			ReproLog.Write($"case={Case} LOADED");
			await Task.Delay(TimeSpan.FromSeconds(5));
			ReproLog.Write($"case={Case} ALIVE after 5 s");
		};

		return page;
	}

	static Border CreateCard(string reproCase)
	{
		// A card has a shadow color, or a border color, only when it is selected
		var isSelected = reproCase is "color" or "stroke-color";
		Color? color = isSelected ? Colors.Red : null;

		var card = reproCase switch
		{
			"null-color" or "color" => new Border { Shadow = new Shadow { Brush = color } },
			"null-brush" => new Border { Shadow = new Shadow { Brush = null! } },
			"workaround" => new Border { Shadow = color is null ? null : new Shadow { Brush = color } },
			"stroke-null-color" or "stroke-color" => new Border { Stroke = color },
			_ => throw new ArgumentException($"Unknown case: {reproCase}")
		};

		ReproLog.Write($"case={reproCase} shadowBrush={Describe(card.Shadow?.Brush)} strokeBrush={Describe(card.Stroke)}");

		return card;
	}

	static string Describe(Brush? brush) => brush is SolidColorBrush solidBrush
		? $"{solidBrush.GetType().Name}(Color={solidBrush.Color?.ToArgbHex() ?? "null"})"
		: brush?.GetType().Name ?? "null";
}

public static class ReproLog
{
	public static void Write(string message)
	{
		var line = $"SHADOWREPRO {message}";
#if ANDROID
		Android.Util.Log.Info("SHADOWREPRO", line);
#else
		Console.WriteLine(line);
#endif
		// A Windows app has no console, so CI reads a file
		if (Environment.GetEnvironmentVariable("REPRO_LOG") is string path)
		{
			File.AppendAllText(path, line + Environment.NewLine);
		}
	}
}
