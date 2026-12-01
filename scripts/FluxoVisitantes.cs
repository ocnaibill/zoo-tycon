using System.Collections.Generic;
using Godot;

namespace RefugioDoCerrado;

/// <summary>
/// Visitantes decorativos: entram pela esquerda, caminham pela trilha até um recinto
/// construído, observam por um instante (reagindo ao bem-estar do animal) e vão embora.
/// O ritmo acompanha os visitantes calculados pela simulação; não há pathfinding nem
/// simulação individual.
/// </summary>
public partial class FluxoVisitantes : Control
{
	const int MaximoEmCena = 12;
	const float Velocidade = 95f;
	const float VisitantesPorSegundoBase = 30f;
	const int Celula = 16;
	const float Escala = 2f;

	// linhas das folhas de pessoas: baixo, direita, esquerda, cima (4 passos por linha)
	const int Baixo = 0, Direita = 1, Esquerda = 2, Cima = 3;

	readonly RandomNumberGenerator _rng = new();
	readonly List<(Vector2 pos, int bemEstar)> _destinos = new();
	readonly List<Texture2D> _folhas = new();
	float _yTrilha = 300f;
	float _intervalo;
	float _acumulado;

	public int EmCena => GetChildCount();
	public float IntervaloEntreChegadas => _intervalo;

	public override void _Ready()
	{
		MouseFilter = MouseFilterEnum.Ignore;
		_rng.Randomize();
		// todas as folhas de pessoas (no jogo exportado os arquivos aparecem como .png.import/.remap)
		var nomes = new HashSet<string>();
		foreach (var arquivo in DirAccess.GetFilesAt("res://assets/art/pessoas"))
		{
			var nome = arquivo.Replace(".import", "").Replace(".remap", "");
			if (nome.EndsWith(".png") && nomes.Add(nome))
				_folhas.Add(GD.Load<Texture2D>($"res://assets/art/pessoas/{nome}"));
		}
	}

	public void Configurar(IReadOnlyList<Vector2> destinos, float yTrilha, IReadOnlyList<int> bemEstar = null)
	{
		_destinos.Clear();
		if (destinos != null)
			for (var i = 0; i < destinos.Count; i++)
				_destinos.Add((destinos[i], bemEstar != null && i < bemEstar.Count ? bemEstar[i] : 70));
		_yTrilha = yTrilha;
	}

	/// <summary>Define o ritmo a partir da quantidade de visitantes da rodada (0 = ninguém entra).</summary>
	public void DefinirVisitantes(int visitantes)
	{
		_intervalo = visitantes <= 0 || _destinos.Count == 0 ? 0f : VisitantesPorSegundoBase / visitantes;
	}

	public override void _Process(double delta)
	{
		if (_intervalo <= 0f || _destinos.Count == 0 || _folhas.Count == 0) return;
		_acumulado += (float)delta;
		if (_acumulado < _intervalo) return;
		_acumulado = -_rng.RandfRange(0f, _intervalo * 0.8f); // chegadas irregulares
		if (GetChildCount() < MaximoEmCena) Criar();
	}

	void Criar()
	{
		var (destino, bemEstar) = _destinos[_rng.RandiRange(0, _destinos.Count - 1)];
		var visitante = new Visitante(_folhas[_rng.RandiRange(0, _folhas.Count - 1)]);
		AddChild(visitante);

		// os pés ficam ~1 px acima da base da célula
		var pes = visitante.Size.Y - Escala;
		var y = _yTrilha + _rng.RandfRange(-18f, 16f) - pes;
		var xDestino = destino.X + _rng.RandfRange(-70f, 70f) - visitante.Size.X / 2f;
		var inicio = new Vector2(-visitante.Size.X, y);
		var chegada = new Vector2(xDestino, y);
		// destino.Y é a borda do recinto voltada para a trilha: para logo diante da cerca
		var acima = destino.Y < _yTrilha;
		var portao = new Vector2(xDestino, (acima ? destino.Y + 22f : destino.Y - 2f) - pes);
		visitante.Position = inicio;

		var t = visitante.CreateTween();
		var ritmo = _rng.RandfRange(0.75f, 1.3f); // cada um no seu passo: evita fila indiana
		t.SetSpeedScale(ritmo);
		Andar(t, visitante, inicio, chegada, Direita);
		Andar(t, visitante, chegada, portao, acima ? Cima : Baixo);
		t.TweenCallback(Callable.From(() =>
		{
			visitante.Parar(acima ? Cima : Baixo);
			var cabeca = visitante.GetGlobalTransformWithCanvas() * new Vector2(visitante.Size.X / 2f, 6f);
			Juice.Flutuar(Juice.Tex("moeda"), cabeca, 2f, 22f, 0.8f);
		}));
		t.TweenInterval(_rng.RandfRange(0.5f, 0.9f));
		t.TweenCallback(Callable.From(() =>
		{
			var cabeca = visitante.GetGlobalTransformWithCanvas() * new Vector2(visitante.Size.X / 2f, 0f);
			if (bemEstar >= 70) Juice.Flutuar(Juice.Tex(_rng.Randf() < 0.7f ? "emote_coracao" : "emote_feliz"), cabeca, 2.5f, 26f);
			else if (bemEstar < 45) Juice.Flutuar(Juice.Tex(_rng.Randf() < 0.5f ? "emote_triste" : "emote_coracao_partido"), cabeca, 2.5f, 18f, 1.4f);
		}));
		t.TweenInterval(_rng.RandfRange(0.8f, 1.8f));
		Andar(t, visitante, portao, chegada, acima ? Baixo : Cima);
		Andar(t, visitante, chegada, inicio, Esquerda);
		t.TweenCallback(Callable.From(visitante.QueueFree));
	}

	static void Andar(Tween t, Visitante v, Vector2 de, Vector2 para, int direcao)
	{
		t.TweenCallback(Callable.From(() => v.Andar(direcao)));
		t.TweenProperty(v, "position", para, de.DistanceTo(para) / Velocidade);
	}

	/// <summary>Um visitante: quadro animado por direção e leve balanço ao andar.</summary>
	partial class Visitante : TextureRect
	{
		readonly AtlasTexture _atlas;
		int _linha;
		bool _andando;
		float _tempo;

		public Visitante(Texture2D folha)
		{
			_atlas = new AtlasTexture { Atlas = folha, Region = new Rect2(0, 0, Celula, Celula) };
			Texture = _atlas;
			MouseFilter = MouseFilterEnum.Ignore;
			TextureFilter = TextureFilterEnum.Nearest;
			ExpandMode = ExpandModeEnum.IgnoreSize;
			StretchMode = StretchModeEnum.Scale;
			Size = new Vector2(Celula, Celula) * Escala;
			PivotOffset = new Vector2(Size.X / 2f, Size.Y - Escala);
		}

		public void Andar(int linha)
		{
			_linha = linha;
			_andando = true;
		}

		public void Parar(int linha)
		{
			_linha = linha;
			_andando = false;
			Rotation = 0f;
			_atlas.Region = new Rect2(0, _linha * Celula, Celula, Celula);
		}

		public override void _Process(double delta)
		{
			if (!_andando) return;
			_tempo += (float)delta;
			var coluna = (int)(_tempo * 7f) % 4;
			_atlas.Region = new Rect2(coluna * Celula, _linha * Celula, Celula, Celula);
			// gingado do passo
			Rotation = Preferencias.ReduzirMovimento ? 0f : Mathf.Sin(_tempo * 14f) * 0.05f;
		}
	}
}
