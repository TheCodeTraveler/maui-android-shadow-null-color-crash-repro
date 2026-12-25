# .NET MAUI: a shadow with a null color crashes the app on Android

```csharp
Color? shadowColor = isSelected ? Colors.Red : null;

var card = new Border { Shadow = new Shadow { Brush = shadowColor } };
```

With a `null` color, the app crashes on Android when the page opens: `NullReferenceException` in `WrapperView.ShadowChanged`.
On Windows, the same happens with a `null` color as a `Border.Stroke` (`ColorExtensions.ToWindowsColor`).

The C# conversion from `Color` to `Brush` turns a `null` color into `Brush.Default`, a `SolidColorBrush` whose `Color` is `null`. A `null` **Brush** does not crash.

Reported as https://github.com/dotnet/maui/issues/42426.

## Run it

With an Android emulator running:

```sh
dotnet build -t:Run -f net11.0-android
```

## Results

| Case | Code | Android | iOS | Windows |
| --- | --- | --- | --- | --- |
| `null-color` | `Shadow` with a `null` color | **Crashes** | Runs | Runs |
| `color` | `Shadow` with a real color | Runs | Runs | Runs |
| `null-brush` | `Shadow` with a `null` Brush | Runs | Runs | Runs |
| `stroke-null-color` | `Border.Stroke` with a `null` color | Runs | Runs | **Crashes** |
| `workaround` | `Shadow = color is null ? null : new Shadow { Brush = color }` | Runs | Runs | Runs |

The workflow is green only when every result matches. It also runs `stroke-color` (a real Stroke color) on iOS and Windows.

Versions: .NET SDK 11.0.100, workload set 11.0.100.1, Microsoft.Maui.Controls 11.0.20. Android API 36 emulator, iOS 27.2 simulator, Windows Server 2025 (unpackaged app).

CI run: https://github.com/TheCodeTraveler/maui-android-shadow-null-color-crash-repro/actions/runs/51749932476
