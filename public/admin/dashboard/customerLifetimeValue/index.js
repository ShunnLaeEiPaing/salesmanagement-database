function generateClv() {
    const token = localStorage.getItem('token');
    const url = '/members/generateClv';
    return fetch(url, {
        headers: { 'Authorization': `Bearer ${token}` }
    }).then(function (response) {
        return response.json();
    });
}

window.addEventListener('DOMContentLoaded', function () {

    document.querySelector('#generate-clv').onclick = function () {
    
        generateClv()
            .then(function (body) {
                if (body.error) throw new Error(body.error);
                alert("Started Batch Job");

                const tbody = document.querySelector("#clv");
                tbody.innerHTML = '';
                body.forEach(function(result){
                    const row = document.createElement("tr");

                    const idCell = document.createElement("td");
                    const nameCell = document.createElement("td");
                    const clvCell =document.createElement("td");

                    idCell.textContent = result.id;
                    nameCell.textContent = result.username;
                    clvCell.textContent = result.clv !== null ? result.clv : "undefined";

                    row.appendChild(idCell);
                    row.appendChild(nameCell);
                    row.appendChild(clvCell);

                    tbody.appendChild(row);
                })
            })
            .catch(function (error) {
                console.log(error)
            });
    }
});


