using Android.App;
using Android.Content.PM;
using Android.OS;
using Android.Views;
using Microsoft.Xna.Framework;

namespace GalaxySprint;

[Activity(Label = "Galaxy Sprint C#", MainLauncher = true, AlwaysRetainTaskState = true,
    LaunchMode = LaunchMode.SingleInstance, ScreenOrientation = ScreenOrientation.Portrait,
    ConfigurationChanges = ConfigChanges.Orientation | ConfigChanges.Keyboard | ConfigChanges.KeyboardHidden | ConfigChanges.ScreenSize)]
public class MainActivity : AndroidGameActivity
{
    protected override void OnCreate(Bundle bundle)
    {
        base.OnCreate(bundle);
        var game = new Game1();
        SetContentView((View)game.Services.GetService(typeof(View)));
        game.Run();
    }
}
