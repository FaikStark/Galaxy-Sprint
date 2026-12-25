using System.Collections.Generic;
using System.IO;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;

namespace GalaxySprint;

/// make_models.py ile üretilen model: ışık köşe renklerine işlenmiştir.
public class Model3D
{
    record Chunk(byte Kind, VertexBuffer Vertices, IndexBuffer Indices);
    readonly List<Chunk> chunks = new();

    public Model3D(GraphicsDevice device, string name)
    {
        var data = new MemoryStream();
        using (var stream = TitleContainer.OpenStream(name + ".bin")) stream.CopyTo(data);
        data.Position = 0;
        var reader = new BinaryReader(data);
        int count = reader.ReadInt32();
        for (int i = 0; i < count; i++)
        {
            byte kind = reader.ReadByte();
            int nv = reader.ReadInt32(), ni = reader.ReadInt32();
            var vertices = new VertexPositionColor[nv];
            for (int v = 0; v < nv; v++)
            {
                var p = new Vector3(reader.ReadSingle(), reader.ReadSingle(), reader.ReadSingle());
                vertices[v] = new VertexPositionColor(p, new Color(reader.ReadByte(), reader.ReadByte(), reader.ReadByte(), reader.ReadByte()));
            }
            var indices = new short[ni];
            for (int k = 0; k < ni; k++) indices[k] = reader.ReadInt16();
            var vb = new VertexBuffer(device, typeof(VertexPositionColor), nv, BufferUsage.WriteOnly);
            vb.SetData(vertices);
            var ib = new IndexBuffer(device, IndexElementSize.SixteenBits, ni, BufferUsage.WriteOnly);
            ib.SetData(indices);
            chunks.Add(new Chunk(kind, vb, ib));
        }
    }

    /// transparent=true yalnızca cam parçaları çizer.
    public void Draw(BasicEffect effect, Matrix world, bool transparent = false)
    {
        var device = effect.GraphicsDevice;
        effect.World = world;
        foreach (var c in chunks)
        {
            if ((c.Kind == 2) != transparent) continue;
            // 1 = dış çizgi: modelin arka yüzleri çizilir
            device.RasterizerState = c.Kind == 1 ? RasterizerState.CullClockwise : RasterizerState.CullCounterClockwise;
            device.SetVertexBuffer(c.Vertices);
            device.Indices = c.Indices;
            foreach (var pass in effect.CurrentTechnique.Passes)
            {
                pass.Apply();
                device.DrawIndexedPrimitives(PrimitiveType.TriangleList, 0, 0, c.Indices.IndexCount / 3);
            }
        }
    }
}
