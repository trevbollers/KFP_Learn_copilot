using MongoDB.Driver;

namespace KfpApi.Mongo;

public class MongoContext
{
    public IMongoDatabase Database { get; }

    public MongoContext(IConfiguration config)
    {
        var conn = config["MONGO_CONNECTION_STRING"];
        var dbName = config["MONGO_DATABASE_NAME"];

        if (string.IsNullOrWhiteSpace(conn) || string.IsNullOrWhiteSpace(dbName))
            throw new Exception("Mongo configuration missing: MONGO_CONNECTION_STRING or MONGO_DATABASE_NAME.");

        var client = new MongoClient(conn);
        Database = client.GetDatabase(dbName);
    }

    public IMongoCollection<T> Collection<T>(string name)
        => Database.GetCollection<T>(name);
}
