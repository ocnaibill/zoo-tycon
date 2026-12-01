using System.Collections.Generic;
using Godot;

namespace RefugioDoCerrado;

/// <summary>
/// Vida de fundo do mapa, só decorativa: cupinzeiros e tufos de capim (com balanço ao
/// vento), sombras de nuvem passando e borboletas. Fica entre o fundo e os recintos.
/// </summary>
public partial class AmbienteMapa : Control
{
	// posições relativas (0–1) escolhidas para não ficar sob recintos nem árvores
	static readonly Vector2[] Cupinzeiros = { new(0.385f, 0.47f), new(0.95f, 0.47f), new(0.27f, 0.93f), new(0.86f, 0.90f) };
	static readonly Vector2[] Capins =
	{
		new(0.06f, 0.47f), new(0.20f, 0.50f), new(0.31f, 0.45f), new(0.47f, 0.44f), new(0.57f, 0.49f),
		new(0.72f, 0.46f), new(0.81f, 0.44f), new(0.92f, 0.52f), new(0.08f, 0.97f), new(0.70f, 0.97f),
		new(0.96f, 0.72f), new(0.75f, 0.62f), new(0.52f, 0.30f), new(0.43f, 0.06f),
	};

	readonly RandomNumberGenerator _rng = new();
	readonly List<Borboleta> _borboletas = new();
	readonly List<(Vector2 pos, float raio, float vel)> _nuvens = new();
	Texture2D _asaA, _asaB;

	public override void _Ready()
	{
		MouseFilter = MouseFilterEnum.Ignore;
		_rng.Seed = 7;
		var vento = GD.Load<Shader>("res://assets/shaders/balanco_vento.gdshader");
		var reduzido = Preferencias.ReduzirMovimento;

		Texture2D cupim = GD.Load<Texture2D>("res://assets/art/cenario/cupinzeiro.png");
		foreach (var p in Cupinzeiros) Adicionar(cupim, p, 3f, null);

		var capim = GD.Load<Texture2D>("res://assets/art/cenario/capim.png");
		for (var i = 0; i < Capins.Length; i++)
		{
			var m = new ShaderMaterial { Shader = vento };
			m.SetShaderParameter("fase", i * 0.9f);
			m.SetShaderParameter("amplitude", reduzido ? 0f : 3f);
			m.SetShaderParameter("velocidade", 1.8f + (i % 3) * 0.3f);
			Adicionar(capim, Capins[i], 3f, m);
		}

		_asaA = GD.Load<Texture2D>("res://assets/art/fx/borboleta_a.png");
		_asaB = GD.Load<Texture2D>("res://assets/art/fx/borboleta_b.png");
		var quantas = reduzido ? 1 : 3;
		for (var i = 0; i < quantas; i++)
		{
			var b = new Borboleta(_asaA, _asaB, _rng.RandfRange(0f, 100f), new Color(Color.FromHsv(_rng.RandfRange(0.05f, 0.16f), 0.5f, 1f)));
			AddChild(b);
			_borboletas.Add(b);
		}

		for (var i = 0; i < 3; i++)
			_nuvens.Add((new Vector2(_rng.RandfRange(0f, 1f), _rng.RandfRange(0.1f, 0.9f)), _rng.RandfRange(110f, 170f), _rng.RandfRange(0.008f, 0.014f)));
	}

	void Adicionar(Texture2D tex, Vector2 ancora, float escala, Material material)
	{
		if (tex == null) return;
		var tam = tex.GetSize() * escala;
		AddChild(new TextureRect
		{
			Texture = tex,
			MouseFilter = MouseFilterEnum.Ignore,
			TextureFilter = TextureFilterEnum.Nearest,
			ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize,
			StretchMode = TextureRect.StretchModeEnum.Scale,
			AnchorLeft = ancora.X,
			AnchorRight = ancora.X,
			AnchorTop = ancora.Y,
			AnchorBottom = ancora.Y,
			OffsetLeft = -tam.X / 2f,
			OffsetRight = tam.X / 2f,
			OffsetTop = -tam.Y,
			OffsetBottom = 0,
			Material = material,
		});
	}

	public override void _Process(double delta)
	{
		var dt = (float)delta;
		for (var i = 0; i < _nuvens.Count; i++)
		{
			var (pos, raio, vel) = _nuvens[i];
			pos.X += vel * dt * (Preferencias.ReduzirMovimento ? 0.3f : 1f);
			if (pos.X > 1.25f) pos.X = -0.25f;
			_nuvens[i] = (pos, raio, vel);
		}
		foreach (var b in _borboletas) b.Voar(dt, Size);
		QueueRedraw();
	}

	public override void _Draw()
	{
		// sombras suaves de nuvem atravessando o mapa
		foreach (var (pos, raio, _) in _nuvens)
		{
			var c = new Vector2(pos.X * Size.X, pos.Y * Size.Y);
			DrawSetTransform(c, 0f, new Vector2(1.6f, 0.7f));
			DrawCircle(Vector2.Zero, raio, new Color(0.08f, 0.12f, 0.05f, 0.07f));
			DrawCircle(new Vector2(raio * 0.5f, -raio * 0.2f), raio * 0.7f, new Color(0.08f, 0.12f, 0.05f, 0.05f));
			DrawSetTransform(Vector2.Zero, 0f, Vector2.One);
		}
	}

	/// <summary>Borboleta que bate asas e passeia em curvas suaves pelo mapa.</summary>
	partial class Borboleta : TextureRect
	{
		readonly Texture2D _a, _b;
		float _t;

		public Borboleta(Texture2D a, Texture2D b, float fase, Color cor)
		{
			_a = a;
			_b = b;
			_t = fase;
			Texture = a;
			Modulate = cor;
			MouseFilter = MouseFilterEnum.Ignore;
			TextureFilter = TextureFilterEnum.Nearest;
			ExpandMode = ExpandModeEnum.IgnoreSize;
			StretchMode = StretchModeEnum.Scale;
			Size = a.GetSize() * 2f;
		}

		public void Voar(float dt, Vector2 area)
		{
			_t += dt;
			Texture = ((int)(_t * 9f) % 2 == 0) ? _a : _b;
			var x = (Mathf.Sin(_t * 0.13f) * 0.42f + 0.5f) * area.X;
			var y = (Mathf.Sin(_t * 0.21f + 1.3f) * 0.38f + 0.5f) * area.Y + Mathf.Sin(_t * 3.1f) * 6f;
			Position = new Vector2(x, y);
		}
	}
}
