using Godot;
using RefugioDoCerrado.Nucleo;

namespace RefugioDoCerrado;

/// <summary>
/// Ponto de plantio de árvore nativa. Vazio mostra uma cova com muda; plantado, a árvore
/// da espécie balançando ao vento (o ipê solta pétalas). Seleção com anel pulsante no chão.
/// </summary>
public partial class PontoArvore : Button
{
	static Shader _shaderVento;

	public int Ponto { get; set; }

	TextureRect _icone;
	Label _rotulo;
	CpuParticles2D _petalas;
	bool _estavaPlantada;
	bool _plantioPendente;
	bool _jaAplicado;
	bool _plantada;
	bool _selecionado;
	float _tempo;

	public override void _Ready()
	{
		CustomMinimumSize = new Vector2(92, 92);
		ClipContents = false;
		MouseDefaultCursorShape = CursorShape.PointingHand;
		FocusMode = FocusModeEnum.All;
		var vazio = new StyleBoxEmpty();
		foreach (var nome in new[] { "normal", "hover", "pressed", "focus", "disabled" })
			AddThemeStyleboxOverride(nome, vazio);

		_shaderVento ??= GD.Load<Shader>("res://assets/shaders/balanco_vento.gdshader");
		var material = new ShaderMaterial { Shader = _shaderVento };
		material.SetShaderParameter("fase", Ponto * 1.7f);
		material.SetShaderParameter("amplitude", Preferencias.ReduzirMovimento ? 0f : 2.5f);

		_icone = new TextureRect
		{
			Name = "Icone",
			MouseFilter = MouseFilterEnum.Ignore,
			ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize,
			StretchMode = TextureRect.StretchModeEnum.KeepAspectCentered,
			TextureFilter = CanvasItem.TextureFilterEnum.Nearest,
			AnchorRight = 1,
			AnchorBottom = 1,
			OffsetLeft = -2,
			OffsetTop = -14,
			OffsetRight = 2,
			OffsetBottom = -14,
			Material = material,
		};
		AddChild(_icone);

		_rotulo = new Label
		{
			Name = "Rotulo",
			MouseFilter = MouseFilterEnum.Ignore,
			HorizontalAlignment = HorizontalAlignment.Center,
			VerticalAlignment = VerticalAlignment.Center,
			AnchorTop = 1,
			AnchorRight = 1,
			AnchorBottom = 1,
			OffsetLeft = -8,
			OffsetTop = -18,
			OffsetRight = 8,
			OffsetBottom = 2,
		};
		_rotulo.AddThemeFontSizeOverride("font_size", 12);
		_rotulo.AddThemeConstantOverride("outline_size", 4);
		_rotulo.AddThemeColorOverride("font_outline_color", new Color(0.06f, 0.09f, 0.04f, 0.95f));
		AddChild(_rotulo);

		MouseEntered += () =>
		{
			AudioManager.Instancia?.TocarSfx("sfx_clique");
			Escalar(1.08f);
		};
		MouseExited += () => Escalar(1f);
		FocusEntered += QueueRedraw;
		FocusExited += QueueRedraw;
	}

	void Escalar(float alvo)
	{
		PivotOffset = new Vector2(Size.X / 2f, Size.Y);
		CreateTween().TweenProperty(this, "scale", Vector2.One * alvo, 0.12f)
			.SetTrans(Tween.TransitionType.Quad).SetEase(Tween.EaseType.Out);
	}

	static string Rotulo(EspecieArvore especie)
	{
		var nome = especie?.Nome ?? "Árvore";
		if (nome.StartsWith("Ipê", System.StringComparison.OrdinalIgnoreCase)) return "Ipê";
		if (nome.StartsWith("Pequi", System.StringComparison.OrdinalIgnoreCase)) return "Pequi";
		return nome.Length > 10 ? nome[..10] + "…" : nome;
	}

	public void Aplicar(ArvorePlantada arvore, bool selecionado)
	{
		Text = "";
		_plantada = arvore != null;
		_selecionado = selecionado;
		_rotulo.Text = _plantada ? Rotulo(arvore.Especie) : "Plantar";
		TooltipText = _plantada
			? $"{arvore.Especie?.Nome}: +{arvore.Especie?.BonusBemEstar ?? 0} bem-estar, +{arvore.Especie?.BonusVisitantes ?? 0} visitantes. Clique para ver a ficha."
			: "Ponto de plantio. Selecione para plantar uma espécie nativa.";
		_icone.Texture = _plantada
			? arvore.Especie?.CarregarSprite()
			: GD.Load<Texture2D>("res://assets/art/arvores/muda.png");
		// muda é menor: ocupa só a parte de baixo
		_icone.OffsetTop = _plantada ? -14 : 34;
		_icone.OffsetLeft = _plantada ? -2 : 22;
		_icone.OffsetRight = _plantada ? 2 : -22;
		_icone.OffsetBottom = _plantada ? -14 : -16;
		_rotulo.AddThemeColorOverride("font_color", _plantada ? TemaUI.AmbarClaro : TemaUI.Texto);

		var ipe = _plantada && (arvore.Especie?.Nome?.StartsWith("Ipê", System.StringComparison.OrdinalIgnoreCase) ?? false);
		AtualizarPetalas(ipe);

		if (!_jaAplicado)
		{
			// estado inicial da cena (ex.: fase carregada com árvores): sem animação
			_jaAplicado = true;
			_estavaPlantada = _plantada;
		}
		else if (_plantada && !_estavaPlantada)
		{
			// a árvore só "brota" quando o aviso de plantio for fechado (AnimarPlantio)
			_estavaPlantada = true;
			_plantioPendente = true;
			_icone.Scale = Vector2.Zero;
		}
		else if (!_plantada)
		{
			_estavaPlantada = false;
			_plantioPendente = false;
			_icone.Scale = Vector2.One;
		}
		QueueRedraw();
	}

	/// <summary>Muda vira árvore com squash-and-stretch, folhas e poeira.</summary>
	public void AnimarPlantio()
	{
		if (!_plantioPendente) return;
		_plantioPendente = false;
		Juice.Brotar(_icone, 0.6f);
		var base_ = GetGlobalTransformWithCanvas() * new Vector2(Size.X / 2f, Size.Y - 18f);
		Juice.Rajada("folha_anim", base_ - new Vector2(0, 30), 12, 150f, 200f, 2.5f, 1.1f, 6);
		Juice.AnimacaoUnica("poeira_anel", 8, base_, 3f, 18f);
	}

	void AtualizarPetalas(bool ativo)
	{
		if (!ativo)
		{
			_petalas?.QueueFree();
			_petalas = null;
			return;
		}
		if (_petalas != null) return;
		_petalas = new CpuParticles2D
		{
			Name = "Petalas",
			Texture = GD.Load<Texture2D>("res://assets/art/fx/petala.png"),
			Amount = Preferencias.ReduzirMovimento ? 2 : 5,
			Lifetime = 3.2f,
			EmissionShape = CpuParticles2D.EmissionShapeEnum.Rectangle,
			EmissionRectExtents = new Vector2(30, 14),
			Direction = Vector2.Down,
			Spread = 30f,
			InitialVelocityMin = 6f,
			InitialVelocityMax = 18f,
			Gravity = new Vector2(10f, 14f),
			ScaleAmountMin = 1.5f,
			ScaleAmountMax = 2.5f,
			AngularVelocityMin = -90f,
			AngularVelocityMax = 90f,
			TextureFilter = CanvasItem.TextureFilterEnum.Nearest,
			Position = new Vector2(46, 22),
		};
		var fade = new Gradient();
		fade.SetColor(0, Colors.White);
		fade.SetColor(1, new Color(1, 1, 1, 0));
		_petalas.ColorRamp = fade;
		AddChild(_petalas);
	}

	public override void _Process(double delta)
	{
		if (!_selecionado && !HasFocus()) return;
		_tempo += (float)delta;
		QueueRedraw();
	}

	public override void _Draw()
	{
		var base_ = new Vector2(Size.X / 2f, Size.Y - 20f);
		// sombra da copa / cova de plantio
		DrawSetTransform(base_, 0f, new Vector2(1f, 0.32f));
		if (_plantada)
			DrawCircle(Vector2.Zero, 34f, new Color(0.05f, 0.08f, 0.03f, 0.30f));
		else
		{
			DrawCircle(Vector2.Zero, 26f, new Color(0.45f, 0.30f, 0.18f, 0.75f));
			DrawCircle(Vector2.Zero, 20f, new Color(0.36f, 0.23f, 0.13f, 0.85f));
		}
		if (_selecionado || HasFocus())
		{
			var pulso = 0.5f + 0.5f * Mathf.Sin(_tempo * 4.5f);
			var cor = _selecionado ? new Color(TemaUI.AmbarClaro, 0.55f + 0.45f * pulso) : new Color(1, 1, 1, 0.6f);
			DrawArc(Vector2.Zero, 40f + pulso * 3f, 0f, Mathf.Tau, 48, cor, 3f / 0.32f * 0.45f);
		}
		DrawSetTransform(Vector2.Zero, 0f, Vector2.One);
	}
}
