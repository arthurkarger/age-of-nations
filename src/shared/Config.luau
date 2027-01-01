return table.freeze({
    Name="Age of Nations", Version="0.1.0",
    MapSize=1024, CameraHeight=105, MinCameraHeight=30, MaxCameraHeight=285,
    CameraTiltOffset=0.53, CameraFov=55, StartYear=1800, YearSeconds=45,
    IncomeSeconds=5, StartingMoney=120, StartingFood=90, StartingResources=100, StartingCapacity=10,
    Nations={
        FR={Name="França", Capital="Paris", Flag="FR", X=-200,Z=160,W=250,D=225,Color=Color3.fromRGB(77,126,184)},
        GB={Name="Grã-Bretanha", Capital="Londres", Flag="GB", X=-250,Z=-140,W=200,D=230,Color=Color3.fromRGB(184,77,74)},
        DK={Name="Dinamarca-Noruega", Capital="Copenhague", Flag="DK", X=15,Z=-125,W=200,D=220,Color=Color3.fromRGB(168,88,109)},
        SE={Name="Suécia", Capital="Estocolmo", Flag="SE", X=265,Z=-165,W=220,D=265,Color=Color3.fromRGB(206,178,79)},
    },
    NationOrder={"FR","GB","DK","SE"},
    Buildings={
        House={Name="Casa",Resources=25,Money=0,Radius=9},
        Farm={Name="Fazenda",Resources=30,Money=10,Radius=13},
        Barracks={Name="Quartel",Resources=50,Money=15,Radius=12},
    },
    Troops={
        Villager={Name="Aldeão",Food=20,Money=0,Speed=12},
        Soldier={Name="Soldado",Food=25,Money=20,Speed=15},
    }
})
