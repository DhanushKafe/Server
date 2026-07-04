Config = {}

-- Presets for Primary Paint Colors (GTA V Color ID mapping)
Config.Colors = {
    { label = "Classic Black", id = 0 },
    { label = "Pure White", id = 111 },
    { label = "Torino Red", id = 27 },
    { label = "Mariner Blue", id = 64 },
    { label = "Sterling Silver", id = 4 },
    { label = "Race Yellow", id = 88 },
    { label = "Lime Green", id = 50 },
    { label = "Hot Pink", id = 135 }
}

-- 3 Dealership Locations, Peds, Spawners, and Catalog Configs
Config.Dealerships = {
    sports = {
        label = "Sports Dealership",
        jobName = "cardealer",
        displayPositions = {
            vector4(-45.3, -1094.0, 25.4, 300.0),
            vector4(-41.8, -1098.3, 25.4, 300.0),
            vector4(-48.4, -1096.5, 25.4, 300.0),
            vector4(-44.1, -1102.5, 25.4, 300.0)
        },
        ped = {
            coords = vector3(-32.9, -1104.9, 25.4),
            heading = 320.0,
            model = "a_m_y_business_01",
            label = "Press [E] to browse Sports Showroom"
        },
        desk = {
            coords = vector3(-44.7, -1098.2, 25.4),
            label = "Press [E] for Sports Dealer Operations"
        },
        locker = {
            coords = vector3(-42.2, -1093.4, 25.4),
            label = "Press [E] to toggle Duty"
        },
        spawner = {
            spawnCoords = vector4(-12.4, -1081.2, 25.7, 128.5),
            returnCoords = vector3(-32.9, -1104.9, 26.4),
            demoCoords = vector4(-40.2, -1095.4, 25.4, 320.0),
            duration = 30
        },
        vehicles = {
            {
                model = "turismor",
                name = "Turismo R",
                brand = "Grotti",
                category = "super",
                price = 450000,
                specs = { speed = 92, acceleration = 95, braking = 88, drivetrain = "RWD" },
                description = "A sleek, hybrid electric supercar boasting exceptional aerodynamics and blistering speed. A Grotti classic."
            },
            {
                model = "tempesta",
                name = "Tempesta",
                brand = "Pegassi",
                category = "super",
                price = 680000,
                specs = { speed = 95, acceleration = 98, braking = 90, drivetrain = "AWD" },
                description = "An aggressive Italian hypercar engineered for ultimate cornering speed. Sticks to the asphalt like glue."
            },
            {
                model = "jester",
                name = "Jester",
                brand = "Dinka",
                category = "sports",
                price = 180000,
                specs = { speed = 82, acceleration = 80, braking = 75, drivetrain = "RWD" },
                description = "A modern sports coupe offering a perfect balance of reliability, speed, and aftermarket tuning potential."
            },
            {
                model = "elegy",
                name = "Elegy RH8",
                brand = "Annis",
                category = "sports",
                price = 95000,
                specs = { speed = 80, acceleration = 85, braking = 78, drivetrain = "AWD" },
                description = "Track-tested street legend with high-spec all-wheel drive, built for drift tracks and high-speed highway chases."
            }
        }
    },
    
    bike = {
        label = "Luxury Dealership",
        jobName = "bikedealer",
        displayPositions = {
            vector4(-245.5, -60.2, 28.1, 70.0),
            vector4(-249.1, -61.5, 28.1, 70.0),
            vector4(-252.8, -63.0, 28.1, 70.0),
            vector4(-248.0, -68.0, 28.1, 340.0)
        },
        ped = {
            coords = vector3(-249.9, -61.8, 28.1),
            heading = 350.0,
            model = "a_m_y_business_01",
            label = "Press [E] to browse Luxury Showroom"
        },
        desk = {
            coords = vector3(-252.1, -66.5, 28.1),
            label = "Press [E] for Luxury Dealer Operations"
        },
        locker = {
            coords = vector3(-253.5, -68.0, 28.1),
            label = "Press [E] to toggle Duty"
        },
        spawner = {
            spawnCoords = vector4(-244.0, -56.0, 28.1, 70.0),
            returnCoords = vector3(-249.9, -61.8, 29.1),
            demoCoords = vector4(-246.0, -58.0, 28.1, 70.0),
            duration = 30
        },
        vehicles = {
            {
                model = "bati",
                name = "Bati 801",
                brand = "Pegassi",
                category = "sportbike",
                price = 15000,
                specs = { speed = 88, acceleration = 90, braking = 85, drivetrain = "RWD" },
                description = "High-revving superbike built for speed runs. Light, fast, and highly dangerous in the wrong hands."
            },
            {
                model = "sanchez",
                name = "Sanchez",
                brand = "Maibatsu",
                category = "dirtbike",
                price = 8500,
                specs = { speed = 55, acceleration = 68, braking = 65, drivetrain = "RWD" },
                description = "The ultimate lightweight dirt bike. Built for mountain trails, jumps, and offroad adventures."
            },
            {
                model = "faggio2",
                name = "Faggio Sport",
                brand = "Pegassi",
                category = "scooter",
                price = 3200,
                specs = { speed = 40, acceleration = 45, braking = 50, drivetrain = "RWD" },
                description = "A compact modern street scooter ideal for beach cruising and short city deliveries."
            },
            {
                model = "gargoyle",
                name = "Gargoyle",
                brand = "Western",
                category = "cruiser",
                price = 22000,
                specs = { speed = 75, acceleration = 72, braking = 70, drivetrain = "RWD" },
                description = "A vintage chopper-style cruiser packing high engine power, custom chains, and offroad tread."
            }
        }
    },
    
    oldage = {
        label = "Premium Dealership",
        jobName = "classicdealer",
        displayPositions = {
            vector4(-801.5, -225.0, 37.2, 110.0),
            vector4(-804.8, -226.2, 37.2, 110.0),
            vector4(-808.2, -227.4, 37.2, 110.0),
            vector4(-812.0, -222.0, 37.2, 20.0)
        },
        ped = {
            coords = vector3(-805.3, -226.3, 37.2),
            heading = 110.0,
            model = "a_m_y_business_01",
            label = "Press [E] to browse Premium Showroom"
        },
        desk = {
            coords = vector3(-800.5, -221.8, 37.2),
            label = "Press [E] for Premium Dealer Operations"
        },
        locker = {
            coords = vector3(-798.2, -218.4, 37.2),
            label = "Press [E] to toggle Duty"
        },
        spawner = {
            spawnCoords = vector4(-812.5, -233.0, 37.2, 290.0),
            returnCoords = vector3(-805.3, -226.3, 38.2),
            demoCoords = vector4(-809.0, -229.0, 37.2, 290.0),
            duration = 30
        },
        vehicles = {
            {
                model = "tornado",
                name = "Tornado Classic",
                brand = "Declasse",
                category = "sedan",
                price = 48000,
                specs = { speed = 50, acceleration = 40, braking = 45, drivetrain = "RWD" },
                description = "A gorgeous 1950s American sedan with chrome accents and massive tail fins. A collector's dream."
            },
            {
                model = "stafford",
                name = "Stafford",
                brand = "Enus",
                category = "luxury",
                price = 240000,
                specs = { speed = 55, acceleration = 48, braking = 50, drivetrain = "RWD" },
                description = "An ultra-luxurious vintage saloon representing old-school wealth and ultimate riding comfort."
            },
            {
                model = "peyote",
                name = "Peyote",
                brand = "Vapid",
                category = "convertible",
                price = 35000,
                specs = { speed = 52, acceleration = 42, braking = 48, drivetrain = "RWD" },
                description = "A retro two-door convertible that oozes character and is perfect for low-speed highway cruising."
            },
            {
                model = "roosevelt",
                name = "Roosevelt Limo",
                brand = "Albany",
                category = "limo",
                price = 180000,
                specs = { speed = 58, acceleration = 50, braking = 52, drivetrain = "RWD" },
                description = "An armored retro limousine hailing from the roaring twenties. Elegant, heavy, and legendary."
            }
        }
    }
}
