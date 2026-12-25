using System;
using System.Collections.Generic;
using Android.Content;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Microsoft.Xna.Framework.Input;
using Microsoft.Xna.Framework.Input.Touch;

namespace GalaxySprint;

public class Game1 : Game
{
    enum Mode { Menu, Play, Over }
    enum Kind { Star, Spikes, Rock, Tram }
    class Item { public Kind Kind; public int Lane; public float Z, Y; }

    static readonly float[] Lanes = { -2.3f, 0f, 2.3f };

    readonly GraphicsDeviceManager graphics;
    BasicEffect world3d, flat;
    Model3D[] hero;
    Model3D road0, road1, star, spikes, rock, tram, mush, planet, arch;

    Mode mode = Mode.Menu;
    readonly List<Item> items = new();
    readonly Random random = new();
    int lane = 1, stars, best;
    float x, y, vy, speed, distance, scroll, spawn, time, overTime, runPhase;
    Vector2 touchStart;
    bool swiped;

    public Game1()
    {
        graphics = new GraphicsDeviceManager(this)
        {
            IsFullScreen = true,
            SupportedOrientations = DisplayOrientation.Portrait,
            GraphicsProfile = GraphicsProfile.HiDef,
            PreferMultiSampling = true,
        };
    }

    int Score => (int)distance + stars * 10;

    protected override void LoadContent()
    {
        var d = GraphicsDevice;
        world3d = new BasicEffect(d)
        {
            VertexColorEnabled = true,
            FogEnabled = true,
            FogColor = new Color(255, 143, 115).ToVector3(),
            FogStart = 30f,
            FogEnd = 90f,
        };
        flat = new BasicEffect(d) { VertexColorEnabled = true };
        hero = new Model3D[4];
        for (int i = 0; i < 4; i++) hero[i] = new Model3D(d, "hero" + i);
        road0 = new Model3D(d, "road0"); road1 = new Model3D(d, "road1");
        star = new Model3D(d, "star"); spikes = new Model3D(d, "spikes");
        rock = new Model3D(d, "rock"); tram = new Model3D(d, "tram");
        mush = new Model3D(d, "mush"); planet = new Model3D(d, "planet"); arch = new Model3D(d, "arch");
        best = Prefs.GetInt("best", 0);
    }

    static ISharedPreferences Prefs => Activity.GetSharedPreferences("galaxy", FileCreationMode.Private);

    void Start()
    {
        items.Clear();
        mode = Mode.Play;
        lane = 1; stars = 0; y = vy = distance = x = 0; speed = 15; spawn = 8;
    }

    void Crash()
    {
        mode = Mode.Over;
        overTime = time;
        if (Score > best)
        {
            best = Score;
            Prefs.Edit().PutInt("best", best).Apply();
        }
    }

    void ReadInput()
    {
        foreach (var touch in TouchPanel.GetState())
        {
            if (touch.State == TouchLocationState.Pressed)
            {
                touchStart = touch.Position;
                swiped = false;
            }
            var d = touch.Position - touchStart;
            float limit = TouchPanel.DisplayWidth * 0.06f;
            if (mode == Mode.Play && !swiped && d.Length() > limit)
            {
                swiped = true;
                if (Math.Abs(d.X) > Math.Abs(d.Y)) lane = Math.Clamp(lane + Math.Sign(d.X), 0, 2);
                else if (d.Y < 0 && y <= 0.01f) vy = 11.5f;
                else if (d.Y > 0 && y > 0) vy = -18f;
            }
            if (touch.State == TouchLocationState.Released && !swiped && mode != Mode.Play && time - overTime > 0.6f)
                Start();
        }
    }

    protected override void Update(GameTime gameTime)
    {
        float dt = Math.Min((float)gameTime.ElapsedGameTime.TotalSeconds, 0.05f);
        time += dt;
        if (GamePad.GetState(PlayerIndex.One).Buttons.Back == ButtonState.Pressed) Activity.MoveTaskToBack(true);
        ReadInput();
        float move = mode == Mode.Play ? speed * dt : mode == Mode.Menu ? 3 * dt : 0;
        scroll += move;
        if (mode == Mode.Play) Play(dt, move);
        base.Update(gameTime);
    }

    void Play(float dt, float move)
    {
        speed = Math.Min(30, speed + dt * 0.2f);
        distance += move * 0.6f;
        runPhase += dt * speed * 0.75f;
        x = MathHelper.Lerp(x, Lanes[lane], 1 - MathF.Exp(-14 * dt));
        vy -= 29 * dt;
        y = Math.Max(0, y + vy * dt);
        if (y == 0) vy = 0;

        spawn -= move;
        if (spawn <= 0)
        {
            SpawnRow();
            spawn = Math.Max(14, speed * 0.8f);
        }
        for (int i = items.Count - 1; i >= 0; i--)
        {
            var item = items[i];
            item.Z += move;
            float reach = item.Kind == Kind.Tram ? 3.3f : 0.8f;
            if (Math.Abs(item.Z) < reach && Math.Abs(Lanes[item.Lane] - x) < 1.1f)
            {
                if (item.Kind == Kind.Star)
                {
                    if (Math.Abs(item.Y - (y + 1)) < 1.3f) { stars++; items.RemoveAt(i); continue; }
                }
                else if (item.Kind == Kind.Tram || y < 1.0f) { Crash(); return; }
            }
            if (item.Z > 10) items.RemoveAt(i);
        }
    }

    void SpawnRow()
    {
        int free = random.Next(3);
        for (int i = 0; i < 3; i++)
        {
            if (i == free)
            {
                for (int k = 0; k < 4; k++) items.Add(new Item { Kind = Kind.Star, Lane = i, Z = -70 - k * 1.8f, Y = 1 });
            }
            else if (random.NextDouble() < 0.65)
            {
                var kind = random.Next(3) switch { 0 => Kind.Spikes, 1 => Kind.Rock, _ => Kind.Tram };
                items.Add(new Item { Kind = kind, Lane = i, Z = -70 });
            }
        }
    }

    protected override void Draw(GameTime gameTime)
    {
        var d = GraphicsDevice;
        d.Clear(Color.Black);
        DrawSky();

        float aspect = d.Viewport.AspectRatio;
        var eye = new Vector3(x * 0.5f, 4.0f + y * 0.5f, 5.6f);
        // dar ve uzun telefonlarda da üç şerit sığsın
        float fov = 2 * MathF.Atan(MathF.Tan(MathHelper.ToRadians(38) / 2 * 1.0f) * MathF.Max(1.7f, 1 / aspect));
        world3d.View = Matrix.CreateLookAt(eye, eye + new Vector3(0, -0.268f, -1), Vector3.Up);
        world3d.Projection = Matrix.CreatePerspectiveFieldOfView(fov, aspect, 0.3f, 250f);
        d.DepthStencilState = DepthStencilState.Default;
        d.BlendState = BlendState.Opaque;

        // gezegen sisin dışında kalır
        world3d.FogEnabled = false;
        planet.Draw(world3d, Matrix.CreateRotationZ(-0.3f) * Matrix.CreateTranslation(12, 17, -100));
        world3d.FogEnabled = true;

        int first = (int)(scroll / 3);
        float shift = scroll % 3;
        for (int i = 0; i < 34; i++)
        {
            var tile = ((first - i) & 1) == 0 ? road0 : road1;
            tile.Draw(world3d, Matrix.CreateTranslation(0, 0, 8 - i * 3 + shift));
        }
        for (int i = 0; i < 12; i++)
        {
            float z = 8 - ((i * 7f - scroll) % 84 + 84) % 84;
            float side = i % 2 == 0 ? -1 : 1;
            float px = side * (6.8f + i % 3);
            rock.Draw(world3d, Matrix.CreateScale(3f) * Matrix.CreateRotationY(i) * Matrix.CreateTranslation(px, -3, z));
            mush.Draw(world3d, Matrix.CreateScale(1.1f + (i % 4) * 0.2f) * Matrix.CreateTranslation(px, -1, z));
            spikes.Draw(world3d, Matrix.CreateScale(1.2f) * Matrix.CreateTranslation(side * 5f, -1, z + 2));
        }
        arch.Draw(world3d, Matrix.CreateTranslation(0, 0, 10 - (scroll % 90)));

        foreach (var item in items)
        {
            var at = Matrix.CreateTranslation(Lanes[item.Lane], item.Y, item.Z);
            switch (item.Kind)
            {
                case Kind.Star: star.Draw(world3d, Matrix.CreateRotationY(time * 3 + item.Z * 0.2f) * at); break;
                case Kind.Spikes: spikes.Draw(world3d, at); break;
                case Kind.Rock: rock.Draw(world3d, at); break;
                case Kind.Tram: tram.Draw(world3d, at); break;
            }
        }

        var body = mode == Mode.Menu ? hero[0] : hero[(int)(runPhase / MathHelper.PiOver2) % 4];
        float bob = mode == Mode.Play && y == 0 ? MathF.Abs(MathF.Sin(runPhase)) * 0.08f : 0;
        var place = Matrix.CreateScale(1.12f) * Matrix.CreateTranslation(x, y + 0.06f + bob, 0);
        body.Draw(world3d, place);
        d.BlendState = BlendState.AlphaBlend;
        d.DepthStencilState = DepthStencilState.DepthRead;
        body.Draw(world3d, place, true);

        DrawHud();
        base.Draw(gameTime);
    }

    // ---- ekran çizimleri (720 birim genişlik) ----

    readonly List<VertexPositionColor> quads = new();
    float height;

    void Rect(float px, float py, float w, float h, Color top, Color? bottom = null)
    {
        var b = bottom ?? top;
        var a = new VertexPositionColor(new Vector3(px, py, 0), top);
        var c = new VertexPositionColor(new Vector3(px + w, py, 0), top);
        var e = new VertexPositionColor(new Vector3(px + w, py + h, 0), b);
        var f = new VertexPositionColor(new Vector3(px, py + h, 0), b);
        quads.AddRange(new[] { a, c, e, a, e, f });
    }

    void Flush()
    {
        if (quads.Count == 0) return;
        var d = GraphicsDevice;
        var v = d.Viewport;
        height = 720f * v.Height / v.Width;
        flat.Projection = Matrix.CreateOrthographicOffCenter(0, 720, height, 0, 0, 1);
        d.DepthStencilState = DepthStencilState.None;
        d.RasterizerState = RasterizerState.CullNone;
        d.BlendState = BlendState.AlphaBlend;
        foreach (var pass in flat.CurrentTechnique.Passes)
        {
            pass.Apply();
            d.DrawUserPrimitives(PrimitiveType.TriangleList, quads.ToArray(), 0, quads.Count / 3);
        }
        quads.Clear();
    }

    void DrawSky()
    {
        height = 720f * GraphicsDevice.Viewport.Height / GraphicsDevice.Viewport.Width;
        var night = new Color(13, 23, 77);
        var violet = new Color(71, 56, 158);
        var pink = new Color(217, 89, 158);
        var peach = new Color(255, 143, 115);
        Rect(0, 0, 720, height * 0.14f, night, violet);
        Rect(0, height * 0.14f, 720, height * 0.12f, violet, pink);
        Rect(0, height * 0.26f, 720, height * 0.08f, pink, peach);
        Rect(0, height * 0.34f, 720, height * 0.66f, peach);
        for (int i = 0; i < 40; i++) Rect(i * 137 % 720, i * 89 % (int)(height * 0.2f), 3, 3, Color.White);
        Flush();
    }

    // 3x5 piksel yazı tipi
    static readonly Dictionary<char, string> Font = new()
    {
        ['0'] = "111101101101111", ['1'] = "010110010010111", ['2'] = "111001111100111", ['3'] = "111001111001111",
        ['4'] = "101101111001001", ['5'] = "111100111001111", ['6'] = "111100111101111", ['7'] = "111001001001001",
        ['8'] = "111101111101111", ['9'] = "111101111001111", ['A'] = "010101111101101", ['B'] = "110101110101110",
        ['D'] = "110101101101110", ['E'] = "111100110100111", ['I'] = "111010010010111", ['K'] = "101101110101101",
        ['N'] = "101111111111101", ['O'] = "010101101101010", ['R'] = "110101110101101", ['T'] = "111010010010010",
        ['Y'] = "101101010010010", ['Z'] = "111001010100111", ['U'] = "101101101101111", [' '] = "000000000000000",
    };

    void Text(string text, float py, float size, Color color)
    {
        float px = 360 - (text.Length * 4 - 1) * size / 2;
        foreach (char ch in text)
        {
            var bits = Font[ch];
            for (int i = 0; i < 15; i++)
                if (bits[i] == '1')
                {
                    Rect(px + i % 3 * size + size * 0.2f, py + i / 3 * size + size * 0.2f, size, size, new Color(20, 10, 50));
                    Rect(px + i % 3 * size, py + i / 3 * size, size, size, color);
                }
            px += 4 * size;
        }
    }

    void DrawHud()
    {
        if (mode == Mode.Play)
        {
            Text(Score.ToString(), 60, 14, Color.White);
            Text(stars.ToString(), 155, 8, Color.Gold);
        }
        else if (mode == Mode.Menu)
        {
            Text("DOKUN", height * 0.78f, 18, Color.White);
            if (best > 0) Text(best.ToString(), 90, 12, Color.Gold);
        }
        else
        {
            Rect(0, 0, 720, height, new Color(10, 5, 35) * 0.55f);
            Text(Score.ToString(), height * 0.25f, 28, Color.White);
            Text(best.ToString(), height * 0.40f, 12, Color.Gold);
            Text("TEKRAR", height * 0.65f, 16, Color.White);
        }
        Flush();
    }
}
