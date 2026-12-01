using Godot;

namespace RefugioDoCerrado;

/// <summary>
/// Preferências de acessibilidade persistidas em user://config.cfg (seção "acessibilidade").
/// "Reduzir movimento" desliga tremores, partículas abundantes e balanços contínuos.
/// </summary>
public static class Preferencias
{
	const string CaminhoConfig = "user://config.cfg";
	static bool _carregado;
	static bool _reduzirMovimento;

	public static bool ReduzirMovimento
	{
		get
		{
			Carregar();
			return _reduzirMovimento;
		}
		set
		{
			Carregar();
			_reduzirMovimento = value;
			var cfg = new ConfigFile();
			cfg.Load(CaminhoConfig);
			cfg.SetValue("acessibilidade", "reduzir_movimento", value);
			cfg.Save(CaminhoConfig);
		}
	}

	static void Carregar()
	{
		if (_carregado) return;
		_carregado = true;
		var cfg = new ConfigFile();
		if (cfg.Load(CaminhoConfig) == Error.Ok)
			_reduzirMovimento = (bool)cfg.GetValue("acessibilidade", "reduzir_movimento", false);
	}
}
