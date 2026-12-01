using Godot;
using RefugioDoCerrado.Nucleo;

namespace RefugioDoCerrado;

public enum EstadoPonto { Livre, Bloqueado, Construido }

/// <summary>
/// Ponto do mapa onde um recinto pode ser construído. Desenha o terreno e a cerca de
/// madeira (com animação de construção), mostra o animal vivo andando lá dentro e
/// destaca a seleção com um contorno pulsante.
/// </summary>
public partial class PontoRecinto : Button
{
	static readonly Color Madeira = new(0.58f, 0.40f, 0.22f);
	static readonly Color MadeiraClara = new(0.74f, 0.55f, 0.32f);
	static readonly Color MadeiraEscura = new(0.30f, 0.20f, 0.11f);
	static readonly Color Capim = new(0.56f, 0.60f, 0.30f);
	static readonly Color Terra = new(0.70f, 0.50f, 0.32f);

	const float Margem = 8f;
	const float EspacoPostes = 26f;

	Label _titulo;
	Label _detalhe;
	Label _selo;
	AnimalVivo _animal;
	EspecieAnimal _especieAnimal;

	EstadoPonto? _estado;
	bool _selecionado;
	float _progresso = 1f;
	bool _construcaoPendente;
	float _tempo;

	public AnimalVivo Animal => _animal;

	public override void _Ready()
	{
		ClipContents = true;
		MouseDefaultCursorShape = CursorShape.PointingHand;
		FocusMode = FocusModeEnum.All;
		var vazio = new StyleBoxEmpty();
		foreach (var nome in new[] { "normal", "hover", "pressed", "focus", "disabled" })
			AddThemeStyleboxOverride(nome, vazio);

		_titulo = new Label
		{
			Name = "Titulo",
			MouseFilter = MouseFilterEnum.Ignore,
			HorizontalAlignment = HorizontalAlignment.Center,
			VerticalAlignment = VerticalAlignment.Center,
			AnchorLeft = 0.14f,
			AnchorTop = 1,
			AnchorRight = 0.86f,
			AnchorBottom = 1,
			OffsetTop = -50,
			OffsetBottom = -24,
		};
		var placa = new StyleBoxFlat
		{
			BgColor = Madeira,
			BorderColor = MadeiraEscura,
			ContentMarginLeft = 6,
			ContentMarginRight = 6,
		};
		placa.SetBorderWidthAll(2);
		placa.BorderWidthTop = 1;
		placa.SetCornerRadiusAll(4);
		placa.ShadowColor = new Color(0, 0, 0, 0.3f);
		placa.ShadowSize = 2;
		placa.ShadowOffset = new Vector2(0, 2);
		_titulo.AddThemeStyleboxOverride("normal", placa);
		_titulo.AddThemeFontSizeOverride("font_size", 15);
		_titulo.AddThemeColorOverride("font_color", new Color(1f, 0.95f, 0.84f));
		_titulo.AddThemeColorOverride("font_shadow_color", new Color(0.2f, 0.12f, 0.05f, 0.8f));
		_titulo.AddThemeConstantOverride("shadow_offset_y", 1);
		var negrito = GD.Load<FontFile>("res://assets/fonts/AtkinsonHyperlegible-Bold.ttf");
		if (negrito != null) _titulo.AddThemeFontOverride("font", negrito);
		AddChild(_titulo);

		_detalhe = NovoRotuloContornado("Detalhe", 11);
		_detalhe.AnchorLeft = 0;
		_detalhe.AnchorTop = 1;
		_detalhe.AnchorRight = 1;
		_detalhe.AnchorBottom = 1;
		_detalhe.OffsetLeft = 4;
		_detalhe.OffsetRight = -4;
		_detalhe.OffsetTop = -23;
		_detalhe.OffsetBottom = -4;
		AddChild(_detalhe);

		_selo = NovoRotuloContornado("Selo", 11);
		_selo.AnchorRight = 1;
		_selo.OffsetLeft = 6;
		_selo.OffsetRight = -6;
		_selo.OffsetTop = 6;
		_selo.OffsetBottom = 24;
		AddChild(_selo);

		MouseEntered += () =>
		{
			AudioManager.Instancia?.TocarSfx("sfx_clique");
			Escalar(1.035f);
		};
		MouseExited += () => Escalar(1f);
		FocusEntered += QueueRedraw;
		FocusExited += QueueRedraw;
		Resized += () => PivotOffset = Size / 2f;
	}

	static Label NovoRotuloContornado(string nome, int tamanho)
	{
		var l = new Label
		{
			Name = nome,
			MouseFilter = MouseFilterEnum.Ignore,
			HorizontalAlignment = HorizontalAlignment.Center,
			VerticalAlignment = VerticalAlignment.Center,
		};
		l.AddThemeFontSizeOverride("font_size", tamanho);
		l.AddThemeColorOverride("font_color", new Color(1f, 0.97f, 0.88f));
		l.AddThemeColorOverride("font_outline_color", new Color(0.08f, 0.10f, 0.05f, 0.95f));
		l.AddThemeConstantOverride("outline_size", 4);
		return l;
	}

	void Escalar(float alvo)
	{
		PivotOffset = Size / 2f;
		CreateTween().TweenProperty(this, "scale", Vector2.One * alvo, 0.12f)
			.SetTrans(Tween.TransitionType.Quad).SetEase(Tween.EaseType.Out);
	}

	public void Aplicar(string titulo, string detalhe, EstadoPonto estado, bool selecionado, EspecieAnimal especie, int bemEstar)
	{
		Text = "";
		TooltipText = detalhe;
		_titulo.Text = titulo;
		_detalhe.Text = detalhe;
		_selo.Text = estado switch
		{
			EstadoPonto.Livre => "LIVRE · clique para construir",
			EstadoPonto.Construido => "ACOLHENDO",
			_ => "BLOQUEADO",
		};
		_selo.HorizontalAlignment = estado == EstadoPonto.Construido ? HorizontalAlignment.Left : HorizontalAlignment.Center;
		_selecionado = selecionado;

		var anterior = _estado;
		_estado = estado;

		if (estado == EstadoPonto.Construido)
		{
			if (_animal == null || _especieAnimal != especie)
			{
				_animal?.QueueFree();
				_especieAnimal = especie;
				_animal = new AnimalVivo
				{
					Name = "Animal",
					AnchorRight = 1,
					AnchorBottom = 1,
					OffsetLeft = Margem + 2,
					OffsetRight = -Margem - 2,
					OffsetTop = 18,
					OffsetBottom = -40,
				};
				AddChild(_animal);
				MoveChild(_animal, 0);
				_animal.Configurar(especie);
				if (anterior == EstadoPonto.Livre) PrepararConstrucao();
			}
			_animal.BemEstar = bemEstar;
		}
		else
		{
			_animal?.QueueFree();
			_animal = null;
			_especieAnimal = null;
			_progresso = 1f;
		}

		MouseDefaultCursorShape = estado == EstadoPonto.Bloqueado ? CursorShape.Arrow : CursorShape.PointingHand;
		Modulate = estado == EstadoPonto.Bloqueado ? new Color(0.8f, 0.8f, 0.76f) : Colors.White;
		QueueRedraw();
	}

	/// <summary>Recinto recém-comprado: fica vazio até <see cref="AnimarConstrucao"/> (após o aviso).</summary>
	void PrepararConstrucao()
	{
		_construcaoPendente = true;
		_progresso = 0f;
		_animal.Visible = false;
	}

	/// <summary>Postes surgem um a um, levanta poeira e o animal entra pelo portão.</summary>
	public void AnimarConstrucao()
	{
		if (!_construcaoPendente || _animal == null) return;
		_construcaoPendente = false;
		var t = CreateTween();
		t.TweenMethod(Callable.From<float>(p => { _progresso = p; QueueRedraw(); }), 0f, 1f, 0.9f);
		t.TweenCallback(Callable.From(() =>
		{
			var g = GetGlobalTransformWithCanvas();
			foreach (var x in new[] { 0.2f, 0.5f, 0.8f })
				Juice.AnimacaoUnica("poeira_anel", 8, g * new Vector2(Size.X * x, Size.Y * 0.68f), 3f, 18f);
			Juice.AnimacaoUnica("fumaca", 6, g * new Vector2(Size.X * 0.5f, Size.Y * 0.45f), 3f, 12f);
			Juice.Tremer(this, 3f, 0.2f);
			_animal.Visible = true;
			_animal.Entrar();
		}));
	}

	public override void _Process(double delta)
	{
		if (!_selecionado && !HasFocus()) return;
		_tempo += (float)delta;
		QueueRedraw();
	}

	public override void _Draw()
	{
		if (_estado == null) return;
		var area = new Rect2(Vector2.Zero, Size).Grow(-Margem);

		switch (_estado)
		{
			case EstadoPonto.Construido:
				DesenharChao(area, Capim, 0.95f);
				DesenharTerra(area);
				DesenharCerca(area, _progresso);
				break;
			case EstadoPonto.Livre:
				DesenharChao(area, Terra, 0.38f);
				DesenharEstacas(area);
				break;
			default:
				DesenharChao(area, new Color(0.18f, 0.20f, 0.16f), 0.55f);
				break;
		}

		if (_selecionado || HasFocus())
		{
			var pulso = 0.55f + 0.45f * Mathf.Sin(_tempo * 4.5f);
			var cor = _selecionado ? new Color(TemaUI.AmbarClaro, 0.5f + 0.5f * pulso) : new Color(1, 1, 1, 0.55f);
			var largura = _selecionado ? 3f + pulso * 1.5f : 2f;
			var anel = new StyleBoxFlat { DrawCenter = false, BorderColor = cor };
			anel.SetBorderWidthAll((int)Mathf.Round(largura));
			anel.SetCornerRadiusAll(12);
			DrawStyleBox(anel, new Rect2(Vector2.Zero, Size).Grow(-2f));
		}
	}

	void DesenharChao(Rect2 area, Color cor, float alfa)
	{
		var chao = new StyleBoxFlat { BgColor = new Color(cor, alfa) };
		chao.SetCornerRadiusAll(10);
		DrawStyleBox(chao, area);
	}

	void DesenharTerra(Rect2 area)
	{
		// mancha de terra batida onde o animal anda
		var centro = new Vector2(area.GetCenter().X, area.Position.Y + area.Size.Y * 0.55f);
		DrawSetTransform(centro, 0f, new Vector2(1f, 0.35f));
		DrawCircle(Vector2.Zero, area.Size.X * 0.42f, new Color(Terra, 0.45f));
		DrawSetTransform(Vector2.Zero, 0f, Vector2.One);
		// tufos de capim
		var rng = new RandomNumberGenerator { Seed = (ulong)(GetIndex() * 97 + 13) };
		for (var i = 0; i < 9; i++)
		{
			var p = area.Position + new Vector2(rng.RandfRange(10, area.Size.X - 10), rng.RandfRange(area.Size.Y * 0.2f, area.Size.Y * 0.62f));
			var c = new Color(0.40f, 0.48f, 0.22f, 0.9f);
			DrawLine(p, p + new Vector2(-3, -6), c, 2f);
			DrawLine(p, p + new Vector2(0, -8), c, 2f);
			DrawLine(p, p + new Vector2(3, -6), c, 2f);
		}
	}

	void DesenharCerca(Rect2 area, float progresso)
	{
		var postes = Postes(area);
		var visiveis = progresso * postes.Count;
		var trilho = new Color(Madeira, Mathf.Clamp(progresso * 1.5f - 0.5f, 0f, 1f));
		if (trilho.A > 0f)
		{
			var a = area.Position + new Vector2(0, 6);
			var b = area.End - new Vector2(0, 6);
			// trilhos de cima/baixo e laterais (portão aberto no meio da esquerda)
			foreach (var y in new[] { a.Y, a.Y + 7, b.Y - 7, b.Y })
				DrawLine(new Vector2(a.X, y), new Vector2(b.X, y), trilho, 3f);
			DrawLine(new Vector2(b.X, a.Y), new Vector2(b.X, b.Y), trilho, 3f);
			var portaoTopo = area.Position.Y + area.Size.Y * 0.35f;
			var portaoBase = area.Position.Y + area.Size.Y * 0.62f;
			DrawLine(new Vector2(a.X, a.Y), new Vector2(a.X, portaoTopo), trilho, 3f);
			DrawLine(new Vector2(a.X, portaoBase), new Vector2(a.X, b.Y), trilho, 3f);
		}

		for (var i = 0; i < postes.Count; i++)
		{
			var local = Mathf.Clamp(visiveis - i, 0f, 1f);
			if (local <= 0f) break;
			// "pop" do poste: cresce passando um pouco do tamanho
			var s = local < 1f ? Mathf.Sin(local * Mathf.Pi * 0.75f) / Mathf.Sin(Mathf.Pi * 0.75f) : 1f;
			DesenharPoste(postes[i], s);
		}
	}

	void DesenharPoste(Vector2 p, float s)
	{
		var w = 6f * s;
		var h = 14f * s;
		var r = new Rect2(p.X - w / 2f, p.Y - h + 4f, w, h);
		DrawRect(r.Grow(1f), MadeiraEscura);
		DrawRect(r, Madeira);
		DrawRect(new Rect2(r.Position, new Vector2(r.Size.X, 2f * s)), MadeiraClara);
	}

	System.Collections.Generic.List<Vector2> Postes(Rect2 area)
	{
		var lista = new System.Collections.Generic.List<Vector2>();
		var a = area.Position + new Vector2(0, 6);
		var b = area.End - new Vector2(0, 6);
		var nx = Mathf.Max(2, Mathf.RoundToInt((b.X - a.X) / EspacoPostes));
		var ny = Mathf.Max(2, Mathf.RoundToInt((b.Y - a.Y) / EspacoPostes));
		for (var i = 0; i <= nx; i++) lista.Add(new Vector2(Mathf.Lerp(a.X, b.X, (float)i / nx), a.Y));
		for (var j = 1; j <= ny; j++) lista.Add(new Vector2(b.X, Mathf.Lerp(a.Y, b.Y, (float)j / ny)));
		for (var i = nx - 1; i >= 0; i--) lista.Add(new Vector2(Mathf.Lerp(a.X, b.X, (float)i / nx), b.Y));
		for (var j = ny - 1; j >= 1; j--)
		{
			var y = Mathf.Lerp(a.Y, b.Y, (float)j / ny);
			var portao = y > area.Position.Y + area.Size.Y * 0.35f && y < area.Position.Y + area.Size.Y * 0.62f;
			if (!portao) lista.Add(new Vector2(a.X, y));
		}
		return lista;
	}

	void DesenharEstacas(Rect2 area)
	{
		// lote demarcado: estacas e corda tracejada
		var corda = new Color(0.93f, 0.86f, 0.66f, 0.85f);
		var r = area.Grow(-4f);
		DrawDashedLine(r.Position, new Vector2(r.End.X, r.Position.Y), corda, 2f, 6f);
		DrawDashedLine(new Vector2(r.End.X, r.Position.Y), r.End, corda, 2f, 6f);
		DrawDashedLine(r.End, new Vector2(r.Position.X, r.End.Y), corda, 2f, 6f);
		DrawDashedLine(new Vector2(r.Position.X, r.End.Y), r.Position, corda, 2f, 6f);
		foreach (var p in new[] { r.Position, new Vector2(r.End.X, r.Position.Y), r.End, new Vector2(r.Position.X, r.End.Y) })
		{
			DrawRect(new Rect2(p.X - 3, p.Y - 8, 6, 12), MadeiraEscura);
			DrawRect(new Rect2(p.X - 2, p.Y - 7, 4, 10), Madeira);
		}
	}
}
