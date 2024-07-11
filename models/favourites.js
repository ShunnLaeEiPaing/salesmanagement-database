const {query} = require('../database');
const { EMPTY_RESULT_ERROR, SQL_ERROR_CODE, UNIQUE_VIOLATION_ERROR, RAISE_EXCEPTION } = require('../errors');

module.exports.addToFavourite = function addToFavourite(memberId, productId){
    const sql = 'CALL addtofavourite($1,$2)';
    console.log ('Creating favourite with ', {memberId,productId});

    return query(sql,[memberId,productId])
    .then(function(result){
        return result;
    })
    .catch(function(error){
        console.error('Error adding to favourites:', error);
        if(error.code === SQL_ERROR_CODE.RAISE_EXCEPTION){
            throw new RAISE_EXCEPTION(error.message);
        }
        throw error;
    });
};

module.exports.updateFav = function updateFav(favId, memberId,remark){
    const sql = 'CALL updatefav($1,$2,$3)';
    console.log('Updating product with',{remark});
    return query(sql, [favId, memberId,remark])
    .then(function(result){
        console.log(`Update successfully`);
    })
    .catch(function(error){
        if(error.code === SQL_ERROR_CODE.RAISE_EXCEPTION){
            throw new RAISE_EXCEPTION(error.message);
        }
        throw error;
    });
};

module.exports.deleteFav = function deleteFav(favId, memberId){
    const sql = 'CALL deletefav($1,$2)';
    return query(sql,[favId,memberId])
    .then(function (result){
        return result;
    })
    .catch(function(error){
        if(error.code === SQL_ERROR_CODE.RAISE_EXCEPTION){
            throw new RAISE_EXCEPTION(error.message);
        }
        throw error;
    })
}

module.exports.getAllfavs = function getAllfavs (member){
    const sql = `SELECT * FROM get_all_favourite($1)`;

    return query(sql,[member])
    .then(function(result){
        const rows = result.rows;
        console.log('All favourite items', rows);
        return rows;
    })
    .catch(function(error){
        if(error.code === SQL_ERROR_CODE.RAISE_EXCEPTION){
            throw new RAISE_EXCEPTION(error.message);
           }
        throw error;
    });
}

module.exports.getSinglefav = function getSinglefav(member,productId) {
    const sql = `SELECT * FROM get_favourite($1,$2)`;
    return query(sql, [member,productId]).then(function (result) {
        const rows = result.rows;

        if (rows.length === 0) {
            throw new EMPTY_RESULT_ERROR(`Product ${productId} not found!`);
        }

        return rows[0];
    })
    .catch(function(error){
        console.error('Error getting favourite item', error);
        if(error.code === SQL_ERROR_CODE.RAISE_EXCEPTION){
            throw new RAISE_EXCEPTION(error.message);
           }
        throw error;
    });
};

module.exports.mostFavCount = function mostFavCount(member){
    const sql = `SELECT * FROM most_favourite_count($1)`;
    return query(sql,[member]).then(function(result){
        const rows = result.rows;
        return rows;
    })
    .catch(function(error){
        console.error('Error getting favourite item', error);
        if(error.code === SQL_ERROR_CODE.RAISE_EXCEPTION){
            throw new RAISE_EXCEPTION(error.message);
           }
        throw error;
    });
}