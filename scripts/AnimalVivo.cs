using Godot;
using RefugioDoCerrado.Nucleo;

namespace RefugioDoCerrado;

/// <summary>
/// Animal animado dentro do recinto: alterna entre parado (respirando) e passeios curtos,
/// vira para o lado em que anda e reage aos cuidados. O bem-estar muda o comportamento:
/// animal bem cuidado anda mais e às vezes mostra um coração; animal mal cuidado fica
/// lento, apagado e mostra um balão triste. É só apresentação: não altera a simulação.
/// </summary>
public partial class AnimalVivo : Control
{
	const float FpsAndar = 10f;
	const float FpsParado = 6f;

	enum Estado { Parado, Andando }

	readonly RandomNumberGenerator _rng = new();
	TextureRect _img;
	AtlasTexture _atlas;
	Texture2D _folhaAndar, _folhaParado;
	int _largura;
	float _escala = 2f;
	Vector2 _quadro;

	Estado _estado = Estado.Parado;
	float _tempoEstado;
	float _tempoQuadro;
	int _quadroAtual;
	float _alvoX;
	float _respira;
	float _proximoBalao;
	bool _entrando;

	/// <summary>Bem-estar do recinto (0–100); controla velocidade, cor e balões.</summary>
	public int BemEstar { get; set; } = 75;

	public override void _Ready()
	{
		MouseFilter = MouseFilterEnum.Ignore;
		_rng.Randomize();
		_proximoBalao = _rng.RandfRange(4f, 9f);
	}

	public void Configurar(EspecieAnimal especie)
	{
		_folhaAndar = especie?.CarregarFolha(especie.SpriteAndar);
		_folhaParado = especie?.CarregarFolha(especie.SpriteParado) ?? _folhaAndar;
		_largura = especie?.LarguraQuadro ?? 64;
		_escala = especie?.EscalaMapa ?? 2f;
		if (_folhaAndar == null) return;

		_quadro = new Vector2(_largura, _folhaAndar.GetHeight());
		_atlas = new AtlasTexture { Atlas = _folhaParado, Region = new Rect2(Vector2.Zero, _quadro) };
		_img = new TextureRect
		{
			Texture = _atlas,
			MouseFilter = MouseFilterEnum.Ignore,
			TextureFilter = TextureFilterEnum.Nearest,
			ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize,
			StretchMode = TextureRect.StretchModeEnum.Scale,
			Size = _quadro * _escala,
		};
		_img.PivotOffset = new Vector2(_img.Size.X / 2f, _img.Size.Y);
		AddChild(_img);
		Resized += Reposicionar;
		CallDeferred(MethodName.Reposicionar);
	}

	float Chao => Size.Y * 0.72f;
	float MinX => 2f;
	float MaxX => Mathf.Max(MinX, Size.X - (_img?.Size.X ?? 0) - 2f);
	float Ritmo => BemEstar < 45 ? 0.45f : BemEstar < 65 ? 0.75f : 1f;

	void Reposicionar()
	{
		if (_img == null || _entrando) return;
		var x = Mathf.Clamp(_img.Position.X == 0 ? (MinX + MaxX) / 2f : _img.Position.X, MinX, MaxX);
		_img.Position = new Vector2(x, Chao - _img.Size.Y);
	}

	/// <summary>Entra pelo portão (borda esquerda) andando até o meio do recinto.</summary>
	public void Entrar()
	{
		if (_img == null) return;
		_entrando = true;
		_img.Position = new Vector2(-_img.Size.X, Chao - _img.Size.Y);
		_alvoX = (MinX + MaxX) / 2f;
		MudarPara(Estado.Andando);
	}

	/// <summary>Pulinho de alegria com squash-and-stretch e um coração.</summary>
	public void Reagir()
	{
		if (_img == null) return;
		var baseY = Chao - _img.Size.Y;
		var t = _img.CreateTween();
		t.TweenProperty(_img, "scale", new Vector2(1.15f, 0.85f), 0.08f);
		t.TweenProperty(_img, "scale", new Vector2(0.9f, 1.12f), 0.1f);
		t.Parallel().TweenProperty(_img, "position:y", baseY - 14f, 0.16f).SetEase(Tween.EaseType.Out).SetTrans(Tween.TransitionType.Quad);
		t.TweenProperty(_img, "position:y", baseY, 0.16f).SetEase(Tween.EaseType.In).SetTrans(Tween.TransitionType.Quad);
		t.Parallel().TweenProperty(_img, "scale", new Vector2(1.12f, 0.88f), 0.16f);
		t.TweenProperty(_img, "scale", Vector2.One, 0.25f).SetTrans(Tween.TransitionType.Elastic).SetEase(Tween.EaseType.Out);
		Juice.Flutuar(Juice.Tex("emote_feliz"), PosicaoCabeca(), 3f);
	}

	/// <summary>Ponto acima da cabeça do animal, em coordenadas globais de canvas.</summary>
	public Vector2 PosicaoCabeca()
	{
		if (_img == null) return GetGlobalTransformWithCanvas() * (Size / 2f);
		var local = _img.Position + new Vector2(_img.Size.X * (_img.FlipH ? 0.7f : 0.3f), 0f);
		return GetGlobalTransformWithCanvas() * local;
	}

	void MudarPara(Estado estado)
	{
		_estado = estado;
		_tempoEstado = estado == Estado.Parado
			? _rng.RandfRange(1.5f, 4f) / Ritmo
			: 0f;
		_quadroAtual = 0;
		_tempoQuadro = 0f;
		if (_atlas != null) _atlas.Atlas = estado == Estado.Andando ? _folhaAndar : _folhaParado;
		if (estado == Estado.Andando && !_entrando)
		{
			// passeio curto para um ponto aleatório
			_alvoX = _rng.RandfRange(MinX, MaxX);
		}
	}

	public override void _Process(double delta)
	{
		if (_img == null) return;
		var dt = (float)delta;
		var folha = _atlas.Atlas;
		var total = Mathf.Max(1, folha.GetWidth() / _largura);

		// quadros
		_tempoQuadro += dt;
		var fps = (_estado == Estado.Andando ? FpsAndar : FpsParado) * Ritmo;
		if (_tempoQuadro >= 1f / fps)
		{
			_tempoQuadro = 0f;
			_quadroAtual = (_quadroAtual + 1) % total;
			_atlas.Region = new Rect2(_quadroAtual * _largura, 0, _quadro.X, _quadro.Y);
		}

		// cor: animal com bem-estar baixo fica apagado
		var alvoCor = BemEstar < 45 ? new Color(0.78f, 0.78f, 0.84f) : Colors.White;
		_img.SelfModulate = _img.SelfModulate.Lerp(alvoCor, dt * 3f);

		if (_estado == Estado.Andando)
		{
			var vel = (_entrando ? 70f : 42f) * Ritmo;
			var x = _img.Position.X;
			var dir = Mathf.Sign(_alvoX - x);
			_img.FlipH = dir > 0; // as folhas olham para a esquerda
			x += dir * vel * dt;
			if ((dir > 0 && x >= _alvoX) || (dir < 0 && x <= _alvoX) || dir == 0)
			{
				x = _alvoX;
				if (_entrando)
				{
					_entrando = false;
					Juice.Flutuar(Juice.Tex("emote_coracao"), PosicaoCabeca(), 3f);
				}
				MudarPara(Estado.Parado);
			}
			_img.Position = new Vector2(x, Chao - _img.Size.Y);
		}
		else
		{
			// respiração: leve estica-encolhe vertical a partir das patas
			_respira += dt * 2.4f * Ritmo;
			if (!Preferencias.ReduzirMovimento)
				_img.Scale = new Vector2(1f, 1f + Mathf.Sin(_respira) * 0.025f);
			_tempoEstado -= dt;
			if (_tempoEstado <= 0f) MudarPara(Estado.Andando);
		}

		// balões de humor de vez em quando
		_proximoBalao -= dt;
		if (_proximoBalao <= 0f)
		{
			_proximoBalao = _rng.RandfRange(7f, 13f);
			if (BemEstar >= 75) Juice.Flutuar(Juice.Tex("emote_coracao"), PosicaoCabeca(), 3f);
			else if (BemEstar < 45)
				Juice.Flutuar(Juice.Tex(_rng.Randf() < 0.5f ? "emote_triste" : "emote_zzz"), PosicaoCabeca(), 3f, 18f, 1.6f);
		}

		QueueRedraw();
	}

	public override void _Draw()
	{
		if (_img == null) return;
		// sombra oval sob as patas
		var centro = new Vector2(_img.Position.X + _img.Size.X / 2f, Chao - 2f);
		var raio = _img.Size.X * 0.32f;
		DrawSetTransform(centro, 0f, new Vector2(1f, 0.22f));
		DrawCircle(Vector2.Zero, raio, new Color(0.05f, 0.07f, 0.03f, 0.28f));
		DrawSetTransform(Vector2.Zero, 0f, Vector2.One);
	}
}
