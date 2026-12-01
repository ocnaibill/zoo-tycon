using Godot;

namespace RefugioDoCerrado.Nucleo;

/// <summary>
/// Dados fixos de uma espécie de animal: identificação, ficha educativa,
/// fontes e o sprite usado no mapa.
/// </summary>
[GlobalClass]
public partial class EspecieAnimal : Resource
{
	[Export] public string Nome { get; set; } = "";
	[Export] public string NomeCientifico { get; set; } = "";
	[Export(PropertyHint.MultilineText)] public string Ficha { get; set; } = "";
	[Export(PropertyHint.MultilineText)] public string Fontes { get; set; } = "";
	[Export] public string SpritePath { get; set; } = "";
	[Export] public Color Cor { get; set; } = new(0.85f, 0.45f, 0.1f);

	/// <summary>Folha (tira horizontal) do ciclo de andar, olhando para a esquerda.</summary>
	[Export] public string SpriteAndar { get; set; } = "";
	/// <summary>Folha (tira horizontal) da animação parada, olhando para a esquerda.</summary>
	[Export] public string SpriteParado { get; set; } = "";
	/// <summary>Largura de cada quadro das folhas, em pixels.</summary>
	[Export] public int LarguraQuadro { get; set; } = 64;
	/// <summary>Escala do sprite no mapa (define o tamanho relativo entre as espécies).</summary>
	[Export] public float EscalaMapa { get; set; } = 2f;

	public Texture2D CarregarFolha(string caminho) =>
		string.IsNullOrWhiteSpace(caminho) || !ResourceLoader.Exists(caminho) ? null : GD.Load<Texture2D>(caminho);

	public Texture2D CarregarSprite()
	{
		if (string.IsNullOrWhiteSpace(SpritePath) || !ResourceLoader.Exists(SpritePath)) return null;
		return GD.Load<Texture2D>(SpritePath);
	}
}
