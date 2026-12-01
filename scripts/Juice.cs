using System;
using Godot;

namespace RefugioDoCerrado;

/// <summary>
/// Pequenos efeitos de "game feel" reutilizáveis: pop/punch de escala, tremor, ícones que
/// flutuam ou voam, rajadas de partículas e chuva de pétalas. Os efeitos que passam por
/// cima da interface são desenhados na <see cref="Camada"/> (definida pela cena da fase).
/// Tudo respeita <see cref="Preferencias.ReduzirMovimento"/>.
/// </summary>
public static class Juice
{
	/// <summary>Camada de efeitos em tela cheia, acima do mapa e dos painéis.</summary>
	public static Control Camada { get; set; }

	static bool Reduzido => Preferencias.ReduzirMovimento;

	public static Texture2D Tex(string nome)
	{
		var caminho = $"res://assets/art/fx/{nome}.png";
		return ResourceLoader.Exists(caminho) ? GD.Load<Texture2D>(caminho) : null;
	}

	/// <summary>Converte uma posição global (canvas) para a coordenada local da camada.</summary>
	static Vector2 Local(Vector2 global) =>
		Camada == null ? global : Camada.GetGlobalTransformWithCanvas().AffineInverse() * global;

	/// <summary>Centro de um Control em coordenadas globais de canvas.</summary>
	public static Vector2 Centro(Control c) =>
		c.GetGlobalTransformWithCanvas() * (c.Size / 2f);

	// ------------------------------------------------------------ escala

	/// <summary>"Punch": cresce rápido e volta com mola. Bom para números e botões.</summary>
	public static void Punch(Control alvo, float forca = 0.18f, float duracao = 0.35f)
	{
		if (alvo == null || !GodotObject.IsInstanceValid(alvo)) return;
		alvo.PivotOffset = alvo.Size / 2f;
		var f = Reduzido ? forca * 0.4f : forca;
		var t = alvo.CreateTween();
		t.TweenProperty(alvo, "scale", Vector2.One * (1f + f), duracao * 0.3f)
			.SetTrans(Tween.TransitionType.Quad).SetEase(Tween.EaseType.Out);
		t.TweenProperty(alvo, "scale", Vector2.One, duracao * 0.7f)
			.SetTrans(Tween.TransitionType.Elastic).SetEase(Tween.EaseType.Out);
	}

	/// <summary>Squash-and-stretch a partir da base (aparecer, plantar, pousar).</summary>
	public static void Brotar(Control alvo, float duracao = 0.5f)
	{
		if (alvo == null) return;
		alvo.PivotOffset = new Vector2(alvo.Size.X / 2f, alvo.Size.Y);
		alvo.Scale = Reduzido ? new Vector2(0.8f, 0.8f) : new Vector2(1.35f, 0.2f);
		var t = alvo.CreateTween();
		if (!Reduzido)
			t.TweenProperty(alvo, "scale", new Vector2(0.85f, 1.2f), duracao * 0.35f)
				.SetTrans(Tween.TransitionType.Quad).SetEase(Tween.EaseType.Out);
		t.TweenProperty(alvo, "scale", Vector2.One, duracao * 0.65f)
			.SetTrans(Tween.TransitionType.Elastic).SetEase(Tween.EaseType.Out);
	}

	/// <summary>Treme a posição e volta exatamente ao ponto de partida.</summary>
	public static void Tremer(Control alvo, float intensidade = 4f, float duracao = 0.25f)
	{
		if (alvo == null || Reduzido) return;
		var origem = alvo.Position;
		var t = alvo.CreateTween();
		var passos = 6;
		for (var i = 0; i < passos; i++)
		{
			var queda = 1f - (float)i / passos;
			var desvio = new Vector2((float)GD.RandRange(-1.0, 1.0), (float)GD.RandRange(-1.0, 1.0)) * intensidade * queda;
			t.TweenProperty(alvo, "position", origem + desvio, duracao / passos);
		}
		t.TweenProperty(alvo, "position", origem, duracao / passos);
	}

	// ------------------------------------------------------------ ícones

	static TextureRect NovoIcone(Texture2D tex, float escala)
	{
		var icone = new TextureRect
		{
			Texture = tex,
			MouseFilter = Control.MouseFilterEnum.Ignore,
			TextureFilter = CanvasItem.TextureFilterEnum.Nearest,
			ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize,
			StretchMode = TextureRect.StretchModeEnum.KeepAspectCentered,
			Size = tex.GetSize() * escala,
		};
		icone.PivotOffset = icone.Size / 2f;
		return icone;
	}

	/// <summary>Ícone que sobe e some (coração, moeda, gota...). Posição global.</summary>
	public static void Flutuar(Texture2D tex, Vector2 posGlobal, float escala = 3f, float subida = 34f, float duracao = 1.0f)
	{
		if (Camada == null || tex == null) return;
		var icone = NovoIcone(tex, escala);
		Camada.AddChild(icone);
		icone.Position = Local(posGlobal) - icone.Size / 2f;
		icone.Scale = Vector2.One * 0.2f;
		var t = icone.CreateTween().SetParallel();
		t.TweenProperty(icone, "scale", Vector2.One, 0.25f).SetTrans(Tween.TransitionType.Back).SetEase(Tween.EaseType.Out);
		t.TweenProperty(icone, "position:y", icone.Position.Y - subida, duracao).SetEase(Tween.EaseType.Out).SetTrans(Tween.TransitionType.Sine);
		t.TweenProperty(icone, "modulate:a", 0f, duracao * 0.4f).SetDelay(duracao * 0.6f);
		t.Chain().TweenCallback(Callable.From(icone.QueueFree));
	}

	/// <summary>Texto curto que sobe e some (ex.: "+$78"). Posição global.</summary>
	public static void TextoFlutuante(string texto, Vector2 posGlobal, Color cor, int tamanho = 20)
	{
		if (Camada == null) return;
		var rotulo = new Label
		{
			Text = texto,
			MouseFilter = Control.MouseFilterEnum.Ignore,
			HorizontalAlignment = HorizontalAlignment.Center,
		};
		rotulo.AddThemeFontSizeOverride("font_size", tamanho);
		rotulo.AddThemeColorOverride("font_color", cor);
		rotulo.AddThemeColorOverride("font_outline_color", new Color(0.06f, 0.08f, 0.05f));
		rotulo.AddThemeConstantOverride("outline_size", 5);
		var negrito = GD.Load<FontFile>("res://assets/fonts/AtkinsonHyperlegible-Bold.ttf");
		if (negrito != null) rotulo.AddThemeFontOverride("font", negrito);
		Camada.AddChild(rotulo);
		rotulo.ResetSize();
		rotulo.Position = Local(posGlobal) - rotulo.Size / 2f;
		var t = rotulo.CreateTween().SetParallel();
		t.TweenProperty(rotulo, "position:y", rotulo.Position.Y - 30f, 1.1f).SetEase(Tween.EaseType.Out).SetTrans(Tween.TransitionType.Cubic);
		t.TweenProperty(rotulo, "modulate:a", 0f, 0.4f).SetDelay(0.75f);
		t.Chain().TweenCallback(Callable.From(rotulo.QueueFree));
	}

	/// <summary>Ícone que voa em arco de um ponto a outro (posições globais).</summary>
	public static void Voar(Texture2D tex, Vector2 deGlobal, Vector2 paraGlobal, Action aoChegar = null, float escala = 1f, float duracao = 0.55f, float atraso = 0f)
	{
		if (Camada == null || tex == null)
		{
			aoChegar?.Invoke();
			return;
		}
		var icone = NovoIcone(tex, escala);
		Camada.AddChild(icone);
		var de = Local(deGlobal) - icone.Size / 2f;
		var para = Local(paraGlobal) - icone.Size / 2f;
		var altura = Mathf.Min(120f, de.DistanceTo(para) * 0.35f) + 20f;
		icone.Position = de;
		icone.Visible = atraso <= 0f;
		var t = icone.CreateTween();
		if (atraso > 0f)
		{
			t.TweenInterval(atraso);
			t.TweenCallback(Callable.From(() => icone.Visible = true));
		}
		t.TweenMethod(Callable.From<float>(p =>
		{
			var pos = de.Lerp(para, p);
			pos.Y -= Mathf.Sin(p * Mathf.Pi) * altura;
			icone.Position = pos;
			icone.Scale = Vector2.One * (1f + Mathf.Sin(p * Mathf.Pi) * 0.35f);
		}), 0f, 1f, duracao).SetTrans(Tween.TransitionType.Sine).SetEase(Tween.EaseType.InOut);
		t.TweenCallback(Callable.From(() =>
		{
			aoChegar?.Invoke();
			icone.QueueFree();
		}));
	}

	// ------------------------------------------------------------ partículas

	/// <summary>Rajada única de partículas (poeira, folhas, moedas) num ponto global.</summary>
	public static void Rajada(string textura, Vector2 posGlobal, int quantidade = 12, float velocidade = 120f, float gravidade = 260f, float escala = 2f, float vida = 0.8f, int quadros = 1)
	{
		if (Camada == null) return;
		var tex = Tex(textura);
		if (tex == null) return;
		var p = new CpuParticles2D
		{
			Texture = tex,
			Emitting = false,
			OneShot = true,
			Explosiveness = 0.92f,
			Amount = Math.Max(1, Reduzido ? quantidade / 3 : quantidade),
			Lifetime = vida,
			Direction = Vector2.Up,
			Spread = 75f,
			InitialVelocityMin = velocidade * 0.5f,
			InitialVelocityMax = velocidade,
			Gravity = new Vector2(0, gravidade),
			ScaleAmountMin = escala * 0.7f,
			ScaleAmountMax = escala * 1.1f,
			AngularVelocityMin = -180f,
			AngularVelocityMax = 180f,
			TextureFilter = CanvasItem.TextureFilterEnum.Nearest,
		};
		var curva = new Curve();
		curva.AddPoint(new Vector2(0, 1));
		curva.AddPoint(new Vector2(0.7f, 1));
		curva.AddPoint(new Vector2(1, 0));
		p.ScaleAmountCurve = curva;
		if (quadros > 1)
		{
			// folha de animação: cada partícula percorre os quadros (ex.: folha girando)
			p.Material = new CanvasItemMaterial { ParticlesAnimation = true, ParticlesAnimHFrames = quadros, ParticlesAnimVFrames = 1, ParticlesAnimLoop = true };
			p.AnimSpeedMin = 1.5f;
			p.AnimSpeedMax = 3f;
			p.AnimOffsetMax = 1f;
		}
		var fade = new Gradient();
		fade.SetColor(0, Colors.White);
		fade.SetColor(1, new Color(1, 1, 1, 0));
		p.ColorRamp = fade;
		Camada.AddChild(p);
		p.Position = Local(posGlobal);
		p.Emitting = true;
		p.Finished += p.QueueFree;
	}

	/// <summary>Toca uma vez uma folha de animação horizontal (poeira, fumaça) num ponto global.</summary>
	public static void AnimacaoUnica(string textura, int quadros, Vector2 posGlobal, float escala = 3f, float fps = 16f)
	{
		if (Camada == null) return;
		var tex = Tex(textura);
		if (tex == null || quadros < 1) return;
		var tam = new Vector2(tex.GetWidth() / quadros, tex.GetHeight());
		var atlas = new AtlasTexture { Atlas = tex, Region = new Rect2(Vector2.Zero, tam) };
		var sprite = NovoIcone(atlas, escala);
		Camada.AddChild(sprite);
		sprite.Position = Local(posGlobal) - sprite.Size / 2f;
		var t = sprite.CreateTween();
		t.TweenMethod(Callable.From<int>(q => atlas.Region = new Rect2(q * tam.X, 0, tam.X, tam.Y)), 0, quadros - 1, quadros / fps);
		t.TweenCallback(Callable.From(sprite.QueueFree));
	}

	/// <summary>Chuva de pétalas de ipê pela tela toda (vitória).</summary>
	public static void ChuvaDePetalas(float duracao = 3.5f)
	{
		if (Camada == null) return;
		var tex = Tex("petala");
		if (tex == null) return;
		var largura = Camada.Size.X;
		var p = new CpuParticles2D
		{
			Texture = tex,
			Amount = Reduzido ? 20 : 90,
			Lifetime = 4.5f,
			OneShot = false,
			EmissionShape = CpuParticles2D.EmissionShapeEnum.Rectangle,
			EmissionRectExtents = new Vector2(largura / 2f, 4f),
			Direction = Vector2.Down,
			Spread = 25f,
			InitialVelocityMin = 40f,
			InitialVelocityMax = 110f,
			Gravity = new Vector2(18f, 40f),
			ScaleAmountMin = 2f,
			ScaleAmountMax = 3.5f,
			AngularVelocityMin = -200f,
			AngularVelocityMax = 200f,
			TextureFilter = CanvasItem.TextureFilterEnum.Nearest,
			Position = new Vector2(largura / 2f, -12f),
		};
		Camada.AddChild(p);
		var t = p.CreateTween();
		t.TweenInterval(duracao);
		t.TweenCallback(Callable.From(() => p.Emitting = false));
		t.TweenInterval(5f);
		t.TweenCallback(Callable.From(p.QueueFree));
	}
}
