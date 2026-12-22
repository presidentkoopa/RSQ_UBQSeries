version "4.12"
// TEST ONLY: takes the roofs off
class FSTest : StaticEventHandler
{
	override void WorldTick()
	{
		if (level.maptime == 30) for (int i = 0; i < level.sectors.Size(); i++) level.sectors[i].SetTexture(1, skyflatnum);
		if (level.maptime == 90) Console.Printf("SKYNOW %s", TexMan.GetName(level.skytexture1));
	}
}
